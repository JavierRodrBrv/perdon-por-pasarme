import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/app/injection.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_text_styles.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/ambient_canvas.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/liquid_glass_container.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/status_pill.dart';
import 'package:perdon_por_pasarme/features/apology_gallery/presentation/bloc/apology_gallery_bloc.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';
import 'package:perdon_por_pasarme/features/permissions/data/datasources/android_platform_bridge_data_source.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';
import 'package:video_player/video_player.dart';

final class ApologyGalleryPage extends StatelessWidget {
  const ApologyGalleryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isWide =
        MediaQuery.sizeOf(context).width >= AppTokens.mobileBreakpoint;

    return AmbientCanvas(
      child: SafeArea(
        bottom: false,
        child: BlocListener<ApologyGalleryBloc, ApologyGalleryState>(
          listenWhen: (previous, current) =>
              previous.lastSyncedCount != current.lastSyncedCount &&
              current.lastSyncedCount != null,
          listener: (context, state) {
            final count = state.lastSyncedCount;
            if (count != null) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(content: Text(l10n.gallerySyncSuccess(count))),
                );
              context.read<ApologyGalleryBloc>().add(
                const ApologyGalleryFeedbackCleared(),
              );
            }
          },
          child: RefreshIndicator(
            color: palette.ctaBackground,
            onRefresh: () async {
              context.read<ApologyGalleryBloc>().add(
                const ApologyGalleryLoaded(),
              );
            },
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppTokens.maxContentWidth,
                ),
                child: BlocBuilder<ApologyGalleryBloc, ApologyGalleryState>(
                  builder: (context, state) {
                    final isSyncing =
                        state.status == ApologyGalleryStatus.syncing;

                    return CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppTokens.space20,
                            AppTokens.space16,
                            AppTokens.space20,
                            AppTokens.space16,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.galleryTitle,
                                            style: textTheme.headlineMedium,
                                          ),
                                          const SizedBox(
                                            height: AppTokens.space4 - 2.0,
                                          ),
                                          Text(
                                            l10n.gallerySubtitle,
                                            style: textTheme.bodyMedium,
                                          ),
                                        ],
                                      ),
                                    ),
                                    StatusPill(
                                      label: l10n.gallerySocialSoon,
                                      tone: StatusPillTone.neutral,
                                    ),
                                  ],
                                ),
                                if (state.hasPendingSync) ...[
                                  const SizedBox(height: AppTokens.space12),
                                  OutlinedButton.icon(
                                    onPressed: isSyncing
                                        ? null
                                        : () => context
                                              .read<ApologyGalleryBloc>()
                                              .add(
                                                const ApologyGallerySyncRetried(),
                                              ),
                                    icon: isSyncing
                                        ? SizedBox(
                                            width: 16.0,
                                            height: 16.0,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.0,
                                              color: palette.textPrimary,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.cloud_upload_outlined,
                                            size: AppTokens.iconSm,
                                          ),
                                    label: Text(l10n.galleryRetrySync),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (state.status == ApologyGalleryStatus.loading &&
                            state.records.isEmpty)
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppTokens.space48,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.0,
                                  color: palette.textPrimary,
                                ),
                              ),
                            ),
                          )
                        else if (state.records.isEmpty)
                          const SliverPadding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppTokens.space20,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: _EmptyGalleryCard(),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.space20,
                            ),
                            sliver: SliverGrid(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: isWide ? 3 : 2,
                                    mainAxisSpacing: AppTokens.space12,
                                    crossAxisSpacing: AppTokens.space12,
                                    childAspectRatio: 0.78,
                                  ),
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final record = state.records[index];
                                  return _ApologyGridCard(
                                    record: record,
                                    onTap: () => _ApologyPlayerSheet.show(
                                      context,
                                      record: record,
                                    ),
                                  );
                                },
                                childCount: state.records.length,
                              ),
                            ),
                          ),
                        const SliverToBoxAdapter(
                          child: SizedBox(height: AppTokens.dockClearance),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _EmptyGalleryCard extends StatelessWidget {
  const _EmptyGalleryCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return LiquidGlassContainer(
      padding: const EdgeInsets.all(AppTokens.space24),
      child: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.subtleFill,
              shape: BoxShape.circle,
              border: Border.all(color: palette.hairlineBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.space16),
              child: Icon(
                Icons.videocam_off_outlined,
                size: AppTokens.iconLg,
                color: palette.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          Text(
            l10n.galleryEmptyTitle,
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            l10n.galleryEmptySubtitle,
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

final class _ApologyGridCard extends StatelessWidget {
  final ApologyVideoRecord record;
  final VoidCallback onTap;

  const _ApologyGridCard({
    required this.record,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final formattedDate = DateFormat.MMMd(l10n.localeName)
        .add_Hm()
        .format(record.createdAt);
    final durationLabel =
        '0:${record.durationSeconds.toString().padLeft(2, '0')}';

    return LiquidGlassContainer(
      onTap: onTap,
      borderRadius: AppTokens.radiusMd,
      padding: const EdgeInsets.all(AppTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              child: ColoredBox(
                color: AppColors.viewfinderSurface,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.darkGlassElevatedTop,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.darkSpecularHighlight,
                          ),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(AppTokens.space12 - 2.0),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            size: AppTokens.iconMd,
                            color: AppColors.darkTextPrimary,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: AppTokens.space8,
                      left: AppTokens.space8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.viewfinderGlassTop,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusPill,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space8,
                            vertical: AppTokens.space4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 11.0,
                                color: AppColors.darkTextPrimary,
                              ),
                              const SizedBox(width: AppTokens.space4),
                              Text(
                                record.visibility ==
                                        ApologyVisibility.privateOnly
                                    ? l10n.galleryVisibilityPrivate
                                    : l10n.galleryVisibilityPublic,
                                style: AppTextStyles.tabularLabel(
                                  AppColors.darkTextPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: AppTokens.space8,
                      bottom: AppTokens.space8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.viewfinderGlassTop,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusPill,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space8,
                            vertical: AppTokens.space4,
                          ),
                          child: Text(
                            durationLabel,
                            style: AppTextStyles.tabularLabel(
                              AppColors.darkTextPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space12 - 2.0),
          Text(
            record.appLabel,
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: AppTokens.space4 - 2.0),
          Text(
            formattedDate,
            style: textTheme.labelSmall?.copyWith(
              color: palette.textSecondary,
              fontFeatures: AppTextStyles.tabularFeatures,
            ),
          ),
        ],
      ),
    );
  }
}

final class _ApologyPlayerSheet extends StatefulWidget {
  final ApologyVideoRecord record;

  const _ApologyPlayerSheet({required this.record});

  static Future<void> show(
    BuildContext context, {
    required ApologyVideoRecord record,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.transparent,
      builder: (_) => _ApologyPlayerSheet(record: record),
    );
  }

  @override
  State<_ApologyPlayerSheet> createState() => _ApologyPlayerSheetState();
}

final class _ApologyPlayerSheetState extends State<_ApologyPlayerSheet> {
  VideoPlayerController? _controller;
  bool _hasVideoFile = false;
  bool _loading = true;
  bool _actionBusy = false;

  Future<void> _showShareOptionsSheet() async {
    if (_actionBusy || !mounted) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.transparent,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.maxContentWidth,
              ),
              child: LiquidGlassContainer(
                elevated: true,
                blurSigma: AppTokens.blurSigmaStrong,
                padding: const EdgeInsets.all(AppTokens.space20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.galleryShareSheetTitle,
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppTokens.space16),
                    _ShareOptionTile(
                      icon: Icons.share_rounded,
                      title: l10n.galleryShareAppsTitle,
                      subtitle: l10n.galleryShareAppsDesc,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(_shareToApps());
                      },
                    ),
                    const SizedBox(height: AppTokens.space12),
                    _ShareOptionTile(
                      icon: Icons.download_rounded,
                      title: l10n.galleryDownloadDeviceTitle,
                      subtitle: l10n.galleryDownloadDeviceDesc,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(_downloadToDevice());
                      },
                    ),
                    const SizedBox(height: AppTokens.space16),
                    OutlinedButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.textPrimary,
                      ),
                      child: Text(
                        l10n.closeAction,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _shareToApps() async {
    if (!mounted || !sl.isRegistered<AndroidPlatformBridgeDataSource>()) {
      return;
    }
    setState(() => _actionBusy = true);
    var shared = false;
    try {
      shared = await sl<AndroidPlatformBridgeDataSource>().shareApologyVideo(
        filePath: widget.record.localFilePath,
        appLabel: widget.record.appLabel,
      );
    } catch (_) {
      shared = false;
    } finally {
      if (mounted) {
        setState(() => _actionBusy = false);
      }
    }
    if (!shared && mounted) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.galleryActionFailed)));
    }
  }

  Future<void> _downloadToDevice() async {
    if (!mounted || !sl.isRegistered<AndroidPlatformBridgeDataSource>()) {
      return;
    }
    setState(() => _actionBusy = true);
    var saved = false;
    try {
      saved = await sl<AndroidPlatformBridgeDataSource>()
          .saveApologyVideoToDevice(
            filePath: widget.record.localFilePath,
            appLabel: widget.record.appLabel,
          );
    } catch (_) {
      saved = false;
    } finally {
      if (mounted) {
        setState(() => _actionBusy = false);
      }
    }
    if (!mounted) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            saved ? l10n.galleryDownloadSuccess : l10n.galleryActionFailed,
          ),
        ),
      );
  }

  @override
  void initState() {
    super.initState();
    unawaited(_initPlayer());
  }

  Future<void> _initPlayer() async {
    final path = widget.record.localFilePath;
    final file = File(path);
    final isPlayableVideo =
        path.toLowerCase().endsWith('.mp4') && await file.exists();
    if (!isPlayableVideo) {
      if (mounted) {
        setState(() {
          _hasVideoFile = false;
          _loading = false;
        });
      }
      return;
    }

    try {
      final controller = VideoPlayerController.file(file);
      await controller.initialize();
      await controller.setLooping(true);
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _hasVideoFile = true;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _hasVideoFile = false;
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    final controller = _controller;
    if (controller != null) {
      unawaited(controller.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final controller = _controller;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppTokens.maxContentWidth),
          child: LiquidGlassContainer(
            elevated: true,
            blurSigma: AppTokens.blurSigmaStrong,
            padding: const EdgeInsets.all(AppTokens.space20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.record.appLabel,
                            style: textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppTokens.space4 - 2.0),
                          Text(
                            l10n.galleryDaysRemainingTag(
                              widget.record.daysRemainingAtAttempt,
                            ),
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    if (_hasVideoFile)
                      LiquidGlassContainer(
                        borderRadius: AppTokens.radiusPill,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.space12,
                          vertical: AppTokens.space8,
                        ),
                        onTap: _actionBusy ? null : _showShareOptionsSheet,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_actionBusy)
                              SizedBox(
                                width: AppTokens.iconSm - 2.0,
                                height: AppTokens.iconSm - 2.0,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.0,
                                  color: palette.textPrimary,
                                ),
                              )
                            else
                              Icon(
                                Icons.share_rounded,
                                size: AppTokens.iconSm - 2.0,
                                color: palette.textPrimary,
                              ),
                            const SizedBox(width: AppTokens.space8),
                            Text(
                              l10n.galleryShareAction,
                              style: textTheme.labelLarge?.copyWith(
                                color: palette.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppTokens.space16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  child: AspectRatio(
                    aspectRatio: controller != null &&
                            controller.value.isInitialized
                        ? controller.value.aspectRatio
                        : 16.0 / 10.0,
                    child: ColoredBox(
                      color: AppColors.viewfinderSurface,
                      child: _loading
                          ? const Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2.0,
                                color: AppColors.darkTextPrimary,
                              ),
                            )
                          : (_hasVideoFile && controller != null)
                          ? Stack(
                              alignment: Alignment.bottomCenter,
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    if (controller.value.isPlaying) {
                                      unawaited(controller.pause());
                                    } else {
                                      unawaited(controller.play());
                                    }
                                    setState(() {});
                                  },
                                  child: VideoPlayer(controller),
                                ),
                                VideoProgressIndicator(
                                  controller,
                                  allowScrubbing: true,
                                  colors: const VideoProgressColors(
                                    playedColor: AppColors.darkVermilion,
                                    bufferedColor: AppColors.darkTrackNeutral,
                                    backgroundColor:
                                        AppColors.viewfinderGlassBottom,
                                  ),
                                ),
                              ],
                            )
                          : Center(
                              child: Padding(
                                padding: const EdgeInsets.all(
                                  AppTokens.space24,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.videocam_off_outlined,
                                      size: AppTokens.iconLg,
                                      color: AppColors.darkTextSecondary,
                                    ),
                                    const SizedBox(height: AppTokens.space12),
                                    Text(
                                      l10n.galleryVideoMissing,
                                      textAlign: TextAlign.center,
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.darkTextSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.ctaBackground,
                    foregroundColor: palette.ctaForeground,
                  ),
                  child: Text(l10n.closeAction),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _ShareOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ShareOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return LiquidGlassContainer(
      borderRadius: AppTokens.radiusMd,
      padding: const EdgeInsets.all(AppTokens.space16),
      onTap: onTap,
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.subtleFill,
              shape: BoxShape.circle,
              border: Border.all(color: palette.hairlineBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.space12 - 2.0),
              child: Icon(
                icon,
                size: AppTokens.iconMd - 2.0,
                color: palette.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                const SizedBox(height: AppTokens.space4 - 2.0),
                Text(subtitle, style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.space8),
          Icon(
            Icons.chevron_right_rounded,
            size: AppTokens.iconMd,
            color: palette.textSecondary,
          ),
        ],
      ),
    );
  }
}
