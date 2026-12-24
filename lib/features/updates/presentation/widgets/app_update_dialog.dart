import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_text_styles.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/liquid_glass_container.dart';
import 'package:perdon_por_pasarme/features/updates/domain/entities/app_update_info.dart';
import 'package:perdon_por_pasarme/features/updates/domain/repositories/app_update_repository.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';

/// Displays the Liquid Glass application update modal dialog.
Future<void> showAppUpdateDialog(
  BuildContext context, {
  required AppUpdateInfo info,
  required AppUpdateRepository repository,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: !info.isMandatory,
    builder: (_) => AppUpdateDialog(info: info, repository: repository),
  );
}

final class AppUpdateDialog extends StatefulWidget {
  final AppUpdateInfo info;
  final AppUpdateRepository repository;

  const AppUpdateDialog({
    required this.info,
    required this.repository,
    super.key,
  });

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

final class _AppUpdateDialogState extends State<AppUpdateDialog> {
  bool _isDownloading = false;
  bool _isInstalling = false;
  bool _needsInstallPermission = false;
  bool _hasDownloadError = false;
  double _downloadProgress = 0.0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _downloadedApkPath;

  bool get _canDirectInstallApk {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    final url = widget.info.apkDownloadUrl;
    return url != null && url.trim().isNotEmpty;
  }

  Future<void> _startDownloadAndInstall() async {
    final apkUrl = widget.info.apkDownloadUrl;
    if (apkUrl == null || apkUrl.trim().isEmpty) {
      await widget.repository.openReleasePage(widget.info.releasePageUrl);
      return;
    }

    setState(() {
      _isDownloading = true;
      _hasDownloadError = false;
      _needsInstallPermission = false;
      _downloadProgress = 0.0;
      _receivedBytes = 0;
      _totalBytes = widget.info.apkSizeBytes ?? 0;
    });

    final result = await widget.repository.downloadUpdateApk(
      downloadUrl: apkUrl,
      onProgress: (progress, receivedBytes, totalBytes) {
        if (!mounted) {
          return;
        }
        setState(() {
          _downloadProgress = progress >= 0 ? progress.clamp(0.0, 1.0) : 0.0;
          _receivedBytes = receivedBytes;
          if (totalBytes > 0) {
            _totalBytes = totalBytes;
          }
        });
      },
    );

    if (!mounted) {
      return;
    }

    await result.fold(
      (_) async {
        setState(() {
          _isDownloading = false;
          _hasDownloadError = true;
        });
      },
      (apkPath) async {
        setState(() {
          _isDownloading = false;
          _downloadProgress = 1.0;
          _downloadedApkPath = apkPath;
        });
        await _installDownloadedApk(apkPath);
      },
    );
  }

  Future<void> _installDownloadedApk(String apkPath) async {
    setState(() {
      _isInstalling = true;
      _hasDownloadError = false;
    });

    final result = await widget.repository.installDownloadedApk(apkPath);
    if (!mounted) {
      return;
    }

    result.fold(
      (_) {
        setState(() {
          _isInstalling = false;
          _hasDownloadError = true;
        });
      },
      (launchedInstaller) {
        setState(() {
          _isInstalling = false;
          _needsInstallPermission = !launchedInstaller;
        });
      },
    );
  }

  Future<void> _dismissForLater() async {
    await widget.repository.dismissVersion(widget.info.latestVersion);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  String _formatProgressLabel() {
    final percent = (_downloadProgress * 100).round().clamp(0, 100);
    final receivedMb = (_receivedBytes / (1024 * 1024)).toStringAsFixed(1);
    if (_totalBytes > 0) {
      final totalMb = (_totalBytes / (1024 * 1024)).toStringAsFixed(1);
      return '$percent% · $receivedMb / $totalMb MB';
    }
    return '$percent%';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final notes = widget.info.releaseNotes.trim().isNotEmpty
        ? widget.info.releaseNotes.trim()
        : l10n.updateDefaultNotes;
    final apkSize = widget.info.formattedApkSize;
    final canDismiss = !widget.info.isMandatory && !_isDownloading;

    return PopScope(
      canPop: canDismiss,
      child: Dialog(
        backgroundColor: AppColors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space20,
          vertical: AppTokens.space24,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420.0),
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
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.subtleFill,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                        border: Border.all(color: palette.hairlineBorder),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppTokens.space12 - 2.0),
                        child: Icon(
                          Icons.system_update_rounded,
                          size: AppTokens.iconMd,
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTokens.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.updateAvailableTitle,
                            style: textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppTokens.space4),
                          Wrap(
                            spacing: AppTokens.space8,
                            runSpacing: AppTokens.space4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                l10n.updateVersionTransition(
                                  widget.info.currentVersion,
                                  widget.info.latestVersion,
                                ),
                                style: AppTextStyles.tabularLabel(
                                  palette.textPrimary,
                                ),
                              ),
                              if (apkSize.isNotEmpty)
                                Text(apkSize, style: textTheme.labelSmall),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.space16),
                Text(l10n.updateReleaseNotesLabel, style: textTheme.labelLarge),
                const SizedBox(height: AppTokens.space8),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.subtleFill,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: palette.hairlineBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.space12),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 160.0),
                      child: SingleChildScrollView(
                        child: Text(notes, style: textTheme.bodyMedium),
                      ),
                    ),
                  ),
                ),
                if (_isDownloading) ...[
                  const SizedBox(height: AppTokens.space16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          l10n.updateDownloading,
                          style: textTheme.labelMedium,
                        ),
                      ),
                      const SizedBox(width: AppTokens.space8),
                      Text(
                        _formatProgressLabel(),
                        style: AppTextStyles.tabularLabel(palette.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                    child: LinearProgressIndicator(
                      value: _downloadProgress > 0 ? _downloadProgress : null,
                      minHeight: 6.0,
                      backgroundColor: palette.trackNeutral,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        palette.ctaBackground,
                      ),
                    ),
                  ),
                ],
                if (_needsInstallPermission && _downloadedApkPath != null) ...[
                  const SizedBox(height: AppTokens.space16),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.amberTint,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: palette.hairlineBorder),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppTokens.space12),
                      child: Text(
                        l10n.updatePermissionNeeded,
                        style: textTheme.bodyMedium?.copyWith(
                          color: palette.amberText,
                        ),
                      ),
                    ),
                  ),
                ],
                if (_hasDownloadError) ...[
                  const SizedBox(height: AppTokens.space16),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.vermilionTint,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: palette.hairlineBorder),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppTokens.space12),
                      child: Text(
                        l10n.updateDownloadError,
                        style: textTheme.bodyMedium?.copyWith(
                          color: palette.vermilionText,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppTokens.space20),
                if (_needsInstallPermission && _downloadedApkPath != null)
                  FilledButton.icon(
                    onPressed: _isInstalling
                        ? null
                        : () => _installDownloadedApk(_downloadedApkPath!),
                    icon: const Icon(
                      Icons.install_mobile_rounded,
                      size: AppTokens.iconSm,
                    ),
                    label: Text(
                      l10n.updateActionInstallAgain,
                      textAlign: TextAlign.center,
                    ),
                  )
                else if (_hasDownloadError || !_canDirectInstallApk)
                  FilledButton.icon(
                    onPressed: () => widget.repository.openReleasePage(
                      widget.info.releasePageUrl,
                    ),
                    icon: const Icon(
                      Icons.open_in_new_rounded,
                      size: AppTokens.iconSm,
                    ),
                    label: Text(
                      l10n.updateActionOpenGithub,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  FilledButton.icon(
                    onPressed: (_isDownloading || _isInstalling)
                        ? null
                        : _startDownloadAndInstall,
                    icon: const Icon(
                      Icons.download_rounded,
                      size: AppTokens.iconSm,
                    ),
                    label: Text(
                      l10n.updateActionNow,
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (canDismiss) ...[
                  const SizedBox(height: AppTokens.space12),
                  OutlinedButton(
                    onPressed: _dismissForLater,
                    child: Text(
                      l10n.updateActionLater,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
