import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:perdon_por_pasarme/app/injection.dart';
import 'package:perdon_por_pasarme/app/router/route_constants.dart';
import 'package:perdon_por_pasarme/core/config/app_config.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_text_styles.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/liquid_glass_container.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/apology_gallery/presentation/bloc/apology_gallery_bloc.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/get_apology_records_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/presentation/bloc/apology_recorder_bloc.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/lockout_trigger.dart';
import 'package:perdon_por_pasarme/features/permissions/data/datasources/android_platform_bridge_data_source.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';

final class LockoutApologyPage extends StatefulWidget {
  final LockoutTrigger trigger;

  const LockoutApologyPage({
    required this.trigger,
    super.key,
  });

  @override
  State<LockoutApologyPage> createState() => _LockoutApologyPageState();
}

final class _LockoutApologyPageState extends State<LockoutApologyPage>
    with SingleTickerProviderStateMixin {
  static const Uuid _uuid = Uuid();
  static const String _recordedUntilPrefix = 'lockout_recorded_until_';

  late final AnimationController _pulseController;
  CameraController? _cameraController;
  VideoPlayerController? _replayController;
  Timer? _countdownTimer;
  bool _isVideoRecording = false;
  bool _finishing = false;
  bool _isReplayMode = false;
  bool _replayReady = false;
  bool _replayAcknowledged = false;
  bool _exitingToHome = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: AppTokens.motionPulse,
    )..repeat(reverse: true);
    unawaited(_startLockoutFlow());
  }

  Future<void> _startLockoutFlow() async {
    if (widget.trigger.isQuotaReachedNotice) {
      return;
    }

    final previousRecord = await _findLatestRecordForPackage();
    if (!mounted) {
      return;
    }
    final prefs = sl.isRegistered<SharedPreferences>()
        ? sl<SharedPreferences>()
        : null;
    final key = '$_recordedUntilPrefix${widget.trigger.packageName}';
    final recordedUntilMs = prefs?.getInt(key);
    final currentLockoutMs = widget.trigger.lockedUntil.millisecondsSinceEpoch;

    if (previousRecord != null && recordedUntilMs == currentLockoutMs) {
      await _startReplayReflectionMode(previousRecord);
      return;
    }

    await _startAutomaticApologyFlow();
  }

  Future<ApologyVideoRecord?> _findLatestRecordForPackage() async {
    try {
      final records = context.read<ApologyGalleryBloc>().state.records;
      for (final record in records) {
        if (record.packageName == widget.trigger.packageName) {
          return record;
        }
      }
    } catch (_) {
      // Fall back to direct repository query below.
    }

    if (sl.isRegistered<GetApologyRecordsUseCase>()) {
      final result = await sl<GetApologyRecordsUseCase>()(const NoParams());
      final loaded = result.valueOrNull;
      if (loaded != null) {
        for (final record in loaded) {
          if (record.packageName == widget.trigger.packageName) {
            return record;
          }
        }
      }
    }
    return null;
  }

  Future<void> _startReplayReflectionMode(ApologyVideoRecord record) async {
    if (!mounted) {
      return;
    }
    setState(() {
      _isReplayMode = true;
      _replayReady = false;
      _replayAcknowledged = false;
    });

    final file = File(record.localFilePath);
    if (!record.localFilePath.endsWith('.mp4') || !file.existsSync()) {
      return;
    }

    try {
      final controller = VideoPlayerController.file(file);
      await controller.initialize();
      await controller.setLooping(false);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(_onReplayVideoTick);
      setState(() {
        _replayController = controller;
        _replayReady = true;
      });
    } catch (_) {
      // Fallback UI shown cleanly if local file cannot be decoded.
    }
  }

  void _onReplayVideoTick() {
    final controller = _replayController;
    if (controller == null ||
        !_replayAcknowledged ||
        _exitingToHome ||
        !mounted) {
      return;
    }
    final value = controller.value;
    if (!value.isInitialized || value.duration <= Duration.zero) {
      return;
    }
    if (!value.isPlaying &&
        value.position >= value.duration - const Duration(milliseconds: 150)) {
      unawaited(_handleExitToHome(context));
    }
  }

  Future<void> _onAcknowledgeReplay() async {
    if (!mounted) {
      return;
    }
    setState(() => _replayAcknowledged = true);
    await _replayController?.play();
  }

  Future<void> _startAutomaticApologyFlow() async {
    final recorderBloc = context.read<ApologyRecorderBloc>();
    recorderBloc.add(const ApologyRecorderPrepared());

    final cameraReady = await _initializeAndStartFrontCamera();
    if (!mounted) {
      return;
    }

    recorderBloc.add(ApologyRecordingStarted(cameraUnavailable: !cameraReady));
    _startTenSecondCountdown();
  }

  Future<bool> _initializeAndStartFrontCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        return false;
      }

      final selected = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        selected,
        ResolutionPreset.medium,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return false;
      }

      await controller.startVideoRecording();
      if (!mounted) {
        await controller.dispose();
        return false;
      }

      setState(() {
        _cameraController = controller;
        _isVideoRecording = true;
      });
      return true;
    } catch (_) {
      await _cameraController?.dispose();
      _cameraController = null;
      _isVideoRecording = false;
      return false;
    }
  }

  void _startTenSecondCountdown() {
    var remaining = AppConfig.apologyDurationSeconds;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      remaining -= 1;
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (remaining > 0) {
        context.read<ApologyRecorderBloc>().add(
          ApologyCountdownTicked(remaining),
        );
      } else {
        timer.cancel();
        unawaited(_finishAndPersistApology());
      }
    });
  }

  Future<void> _finishAndPersistApology() async {
    if (_finishing || !mounted) {
      return;
    }
    _finishing = true;

    final recordId = _uuid.v4();
    final savedPath = await _stopCameraAndPersistFile(recordId);
    if (!mounted) {
      return;
    }

    if (sl.isRegistered<SharedPreferences>()) {
      await sl<SharedPreferences>().setInt(
        '$_recordedUntilPrefix${widget.trigger.packageName}',
        widget.trigger.lockedUntil.millisecondsSinceEpoch,
      );
    }

    if (!mounted) {
      return;
    }

    final now = DateTime.now();
    final remainingDays = widget.trigger.remainingDaysCeilAt(now);
    final record = ApologyVideoRecord(
      id: recordId,
      packageName: widget.trigger.packageName,
      appLabel: widget.trigger.appLabel,
      localFilePath: savedPath,
      daysRemainingAtAttempt: remainingDays < 1 ? 1 : remainingDays,
      createdAt: now,
    );
    context.read<ApologyRecorderBloc>().add(ApologyRecordSaveRequested(record));
  }

  Future<String> _stopCameraAndPersistFile(String recordId) async {
    final controller = _cameraController;
    if (controller != null && _isVideoRecording) {
      try {
        final recordedFile = await controller.stopVideoRecording();
        _isVideoRecording = false;
        return await _copyToPersistentDirectory(recordedFile.path, recordId);
      } catch (_) {
        _isVideoRecording = false;
      }
    }
    return _buildFallbackRelapsePath(recordId);
  }

  Future<String> _copyToPersistentDirectory(
    String sourcePath,
    String recordId,
  ) async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final apologiesDir = Directory(p.join(docsDir.path, 'apologies'));
      if (!await apologiesDir.exists()) {
        await apologiesDir.create(recursive: true);
      }
      final targetPath = p.join(apologiesDir.path, 'apology_$recordId.mp4');
      await File(sourcePath).copy(targetPath);
      return targetPath;
    } catch (_) {
      return sourcePath;
    }
  }

  Future<String> _buildFallbackRelapsePath(String recordId) async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final apologiesDir = Directory(p.join(docsDir.path, 'apologies'));
      if (!await apologiesDir.exists()) {
        await apologiesDir.create(recursive: true);
      }
      final fallbackFile = File(
        p.join(apologiesDir.path, 'relapse_$recordId.log'),
      );
      await fallbackFile.writeAsString(
        '${widget.trigger.packageName}|${DateTime.now().toIso8601String()}',
      );
      return fallbackFile.path;
    } catch (_) {
      return 'relapse_$recordId.log';
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pulseController.dispose();
    final controller = _cameraController;
    if (controller != null) {
      unawaited(controller.dispose());
    }
    final replay = _replayController;
    if (replay != null) {
      replay.removeListener(_onReplayVideoTick);
      unawaited(replay.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final remainingDays = widget.trigger.remainingDaysCeilAt(DateTime.now());
    final displayDays = remainingDays < 1 ? 1 : remainingDays;

    if (widget.trigger.isQuotaReachedNotice) {
      return _buildQuotaReachedScaffold(context, l10n, displayDays);
    }

    if (_isReplayMode) {
      return _buildReplayReflectionScaffold(context, l10n, displayDays);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: BlocConsumer<ApologyRecorderBloc, ApologyRecorderState>(
        listenWhen: (previous, current) =>
            previous.phase != current.phase &&
            current.phase == ApologyRecorderPhase.completed,
        listener: (context, state) {
          context.read<ApologyGalleryBloc>().add(const ApologyGalleryLoaded());
        },
        builder: (context, state) {
          return PopScope(
            canPop: state.isFinished,
            child: Scaffold(
              backgroundColor: AppColors.viewfinderSurface,
              body: Stack(
                fit: StackFit.expand,
                children: [
                  _ViewfinderBackground(
                    controller: _cameraController,
                    cameraUnavailable: state.cameraUnavailable,
                  ),
                  const _ViewfinderScrim(),
                  SafeArea(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppTokens.maxContentWidth,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppTokens.space20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _TopLockoutBar(
                                pillText: l10n.lockoutPillBlockedDays(
                                  widget.trigger.appLabel,
                                  displayDays,
                                ),
                                state: state,
                                pulseAnimation: _pulseController,
                              ),
                              _BottomConfessionalCard(
                                appLabel: widget.trigger.appLabel,
                                remainingDays: displayDays,
                                state: state,
                                onReturnTap: () => _handleReturn(context),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuotaReachedScaffold(
    BuildContext context,
    AppLocalizations l10n,
    int displayDays,
  ) {
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.viewfinderSurface,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.maxContentWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.space20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      children: [
                        LiquidGlassContainer(
                          forceDarkOptical: true,
                          borderRadius: AppTokens.radiusPill,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space16,
                            vertical: AppTokens.space12 - 2.0,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.lock_clock_rounded,
                                size: AppTokens.iconSm - 2.0,
                                color: AppColors.darkAmber,
                              ),
                              const SizedBox(width: AppTokens.space8),
                              Flexible(
                                child: Text(
                                  l10n.lockoutPillBlockedDays(
                                    widget.trigger.appLabel,
                                    displayDays,
                                  ),
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.tabularBody(
                                    AppColors.darkTextPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppTokens.space12),
                        LiquidGlassContainer(
                          forceDarkOptical: true,
                          borderRadius: AppTokens.radiusPill,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space16,
                            vertical: AppTokens.space8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.hourglass_bottom_rounded,
                                size: AppTokens.iconSm - 2.0,
                                color: AppColors.darkAmber,
                              ),
                              const SizedBox(width: AppTokens.space8),
                              Text(
                                l10n.lockoutQuotaBadge,
                                style: AppTextStyles.recTimer(
                                  AppColors.darkAmberText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    LiquidGlassContainer(
                      forceDarkOptical: true,
                      blurSigma: AppTokens.blurSigmaStrong,
                      padding: const EdgeInsets.all(AppTokens.space24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Center(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.darkSubtleFill,
                                border: Border.all(
                                  color: AppColors.darkHairlineBorder,
                                ),
                              ),
                              child: const Padding(
                                padding: EdgeInsets.all(AppTokens.space16),
                                child: Icon(
                                  Icons.timer_off_outlined,
                                  size: AppTokens.iconLg,
                                  color: AppColors.darkAmber,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppTokens.space20),
                          Text(
                            l10n.lockoutQuotaTitle(widget.trigger.appLabel),
                            textAlign: TextAlign.center,
                            style: textTheme.titleLarge?.copyWith(
                              color: AppColors.darkTextPrimary,
                            ),
                          ),
                          const SizedBox(height: AppTokens.space12),
                          Text(
                            l10n.lockoutQuotaBody(displayDays),
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.darkTextPrimary.withValues(
                                alpha: 0.88,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppTokens.space24),
                          FilledButton(
                            onPressed: () => _handleReturn(context),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.darkCtaBackground,
                              foregroundColor: AppColors.darkCtaForeground,
                            ),
                            child: Text(
                              l10n.lockoutQuotaAckAction,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTokens.space12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReplayReflectionScaffold(
    BuildContext context,
    AppLocalizations l10n,
    int displayDays,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final replay = _replayController;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.viewfinderSurface,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (_replayReady && replay != null && replay.value.isInitialized)
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: replay.value.size.width,
                  height: replay.value.size.height,
                  child: VideoPlayer(replay),
                ),
              )
            else
              ColoredBox(
                color: AppColors.viewfinderSurface,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.darkSubtleFill,
                      border: Border.all(color: AppColors.darkHairlineBorder),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(AppTokens.space24),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        size: 44.0,
                        color: AppColors.darkTextPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            const _ViewfinderScrim(),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppTokens.maxContentWidth,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.space20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Column(
                          children: [
                            LiquidGlassContainer(
                              forceDarkOptical: true,
                              borderRadius: AppTokens.radiusPill,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTokens.space16,
                                vertical: AppTokens.space12 - 2.0,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.lock_outline_rounded,
                                    size: AppTokens.iconSm - 2.0,
                                    color: AppColors.darkVermilion,
                                  ),
                                  const SizedBox(width: AppTokens.space8),
                                  Flexible(
                                    child: Text(
                                      l10n.lockoutPillBlockedDays(
                                        widget.trigger.appLabel,
                                        displayDays,
                                      ),
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.tabularBody(
                                        AppColors.darkTextPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppTokens.space12),
                            LiquidGlassContainer(
                              forceDarkOptical: true,
                              borderRadius: AppTokens.radiusPill,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTokens.space16,
                                vertical: AppTokens.space8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.replay_rounded,
                                    size: AppTokens.iconSm - 2.0,
                                    color: AppColors.darkAmber,
                                  ),
                                  const SizedBox(width: AppTokens.space8),
                                  Text(
                                    l10n.lockoutReplayBadge,
                                    style: AppTextStyles.recTimer(
                                      AppColors.darkAmberText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (!_replayAcknowledged)
                          LiquidGlassContainer(
                            forceDarkOptical: true,
                            blurSigma: AppTokens.blurSigmaStrong,
                            padding: const EdgeInsets.all(AppTokens.space20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n.lockoutCannotAccess(
                                    widget.trigger.appLabel,
                                    displayDays,
                                  ),
                                  style: textTheme.labelLarge?.copyWith(
                                    color: AppColors.darkTextPrimary.withValues(
                                      alpha: 0.90,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppTokens.space8),
                                Text(
                                  l10n.lockoutReplayTitle(
                                    widget.trigger.appLabel,
                                  ),
                                  style: textTheme.titleLarge?.copyWith(
                                    color: AppColors.darkTextPrimary,
                                  ),
                                ),
                                const SizedBox(height: AppTokens.space8),
                                Text(
                                  l10n.lockoutReplayWarning,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.darkAmberText,
                                  ),
                                ),
                                const SizedBox(height: AppTokens.space20),
                                FilledButton(
                                  onPressed: () =>
                                      unawaited(_onAcknowledgeReplay()),
                                  style: FilledButton.styleFrom(
                                    backgroundColor:
                                        AppColors.darkCtaBackground,
                                    foregroundColor:
                                        AppColors.darkCtaForeground,
                                  ),
                                  child: Text(
                                    l10n.lockoutReplayAckAction,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Center(
                            child: LiquidGlassContainer(
                              forceDarkOptical: true,
                              borderRadius: AppTokens.radiusPill,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTokens.space20,
                                vertical: AppTokens.space12,
                              ),
                              onTap: () => unawaited(_handleExitToHome(context)),
                              child: Text(
                                l10n.lockoutExitHomeAction,
                                textAlign: TextAlign.center,
                                style: textTheme.labelLarge?.copyWith(
                                  color: AppColors.darkTextPrimary,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleExitToHome(BuildContext context) async {
    if (_exitingToHome || !mounted) {
      return;
    }
    _exitingToHome = true;
    final replay = _replayController;
    if (replay != null && replay.value.isPlaying) {
      unawaited(replay.pause());
    }
    if (sl.isRegistered<AndroidPlatformBridgeDataSource>()) {
      await sl<AndroidPlatformBridgeDataSource>().exitToHome();
    }
    if (!context.mounted) {
      return;
    }
    context.read<ApologyRecorderBloc>().add(const ApologyRecorderReset());
    context.go(RoutePaths.control);
  }

  void _handleReturn(BuildContext context) {
    context.read<ApologyRecorderBloc>().add(const ApologyRecorderReset());
    context.go(RoutePaths.control);
  }
}

final class _ViewfinderScrim extends StatelessWidget {
  const _ViewfinderScrim();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.viewfinderScrimTop,
              AppColors.transparent,
              AppColors.transparent,
              AppColors.viewfinderScrimBottom,
            ],
            stops: [0.0, 0.24, 0.54, 1.0],
          ),
        ),
      ),
    );
  }
}

final class _ViewfinderBackground extends StatelessWidget {
  final CameraController? controller;
  final bool cameraUnavailable;

  const _ViewfinderBackground({
    required this.controller,
    required this.cameraUnavailable,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final activeController = controller;

    if (activeController != null && activeController.value.isInitialized) {
      final previewSize = activeController.value.previewSize;
      if (previewSize != null) {
        return FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: previewSize.height,
            height: previewSize.width,
            child: CameraPreview(activeController),
          ),
        );
      }
      return CameraPreview(activeController);
    }

    return ColoredBox(
      color: AppColors.viewfinderSurface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.space32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.darkSubtleFill,
                  border: Border.all(color: AppColors.darkHairlineBorder),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(AppTokens.space24),
                  child: Icon(
                    Icons.videocam_outlined,
                    size: 40.0,
                    color: AppColors.darkTextPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space16),
              Text(
                cameraUnavailable
                    ? l10n.lockoutCameraUnavailable
                    : l10n.lockoutPreparingStatus,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.darkTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _TopLockoutBar extends StatelessWidget {
  final String pillText;
  final ApologyRecorderState state;
  final Animation<double> pulseAnimation;

  const _TopLockoutBar({
    required this.pillText,
    required this.state,
    required this.pulseAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDone = state.phase == ApologyRecorderPhase.completed;

    return Column(
      children: [
        LiquidGlassContainer(
          forceDarkOptical: true,
          borderRadius: AppTokens.radiusPill,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space16,
            vertical: AppTokens.space12 - 2.0,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: AppTokens.iconSm - 2.0,
                color: AppColors.darkVermilion,
              ),
              const SizedBox(width: AppTokens.space8),
              Flexible(
                child: Text(
                  pillText,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.tabularBody(AppColors.darkTextPrimary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        LiquidGlassContainer(
          forceDarkOptical: true,
          borderRadius: AppTokens.radiusPill,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space16,
            vertical: AppTokens.space8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isDone)
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: AppTokens.iconSm - 2.0,
                  color: AppColors.darkSage,
                )
              else
                FadeTransition(
                  opacity: Tween<double>(begin: 0.25, end: 1.0).animate(
                    pulseAnimation,
                  ),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.darkVermilion,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox(
                      width: AppTokens.recDotSize,
                      height: AppTokens.recDotSize,
                    ),
                  ),
                ),
              const SizedBox(width: AppTokens.space8),
              Text(
                isDone ? l10n.lockoutSavedLabel : l10n.lockoutRecLabel,
                style: AppTextStyles.recTimer(
                  isDone ? AppColors.darkSageText : AppColors.darkVermilionText,
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Text(
                state.formattedCountdown,
                style: AppTextStyles.recTimer(AppColors.darkTextPrimary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

final class _BottomConfessionalCard extends StatelessWidget {
  final String appLabel;
  final int remainingDays;
  final ApologyRecorderState state;
  final VoidCallback onReturnTap;

  const _BottomConfessionalCard({
    required this.appLabel,
    required this.remainingDays,
    required this.state,
    required this.onReturnTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final statusMessage = switch (state.phase) {
      ApologyRecorderPhase.idle ||
      ApologyRecorderPhase.preparing => l10n.lockoutPreparingStatus,
      ApologyRecorderPhase.recording => l10n.lockoutRecordingStatus,
      ApologyRecorderPhase.saving => l10n.lockoutSavingStatus,
      ApologyRecorderPhase.completed => l10n.lockoutDoneStatus,
      ApologyRecorderPhase.failure => state.errorMessage ?? l10n.genericError,
    };

    final progressColor = state.phase == ApologyRecorderPhase.completed
        ? AppColors.darkSage
        : AppColors.darkVermilion;

    return LiquidGlassContainer(
      forceDarkOptical: true,
      blurSigma: AppTokens.blurSigmaStrong,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space16,
        vertical: AppTokens.space12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.lockoutApologyPrompt(appLabel),
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.darkTextPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.space12 - 2.0),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            child: LinearProgressIndicator(
              value: state.phase == ApologyRecorderPhase.saving
                  ? null
                  : state.progress,
              minHeight: 4.0,
              backgroundColor: AppColors.darkTrackNeutral,
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                state.phase == ApologyRecorderPhase.completed
                    ? Icons.check_circle_outline_rounded
                    : Icons.fiber_manual_record_rounded,
                size: AppTokens.iconSm - 4.0,
                color: progressColor,
              ),
              const SizedBox(width: AppTokens.space8),
              Flexible(
                child: Text(
                  statusMessage,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.darkTextPrimary.withValues(alpha: 0.88),
                  ),
                ),
              ),
            ],
          ),
          if (state.isFinished) ...[
            const SizedBox(height: AppTokens.space12),
            FilledButton(
              onPressed: onReturnTap,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.darkCtaBackground,
                foregroundColor: AppColors.darkCtaForeground,
              ),
              child: Text(
                l10n.lockoutReturnAction,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
