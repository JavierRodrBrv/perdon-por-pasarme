import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/liquid_glass_container.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/status_pill.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/entities/android_permissions_status.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/bloc/permissions_bloc.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';

final class PermissionsSheet extends StatelessWidget {
  const PermissionsSheet({super.key});

  static Future<void> show(BuildContext context) {
    final permissionsBloc = context.read<PermissionsBloc>();
    permissionsBloc.add(const PermissionsStatusRequested());
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.transparent,
      builder: (_) => BlocProvider<PermissionsBloc>.value(
        value: permissionsBloc,
        child: const PermissionsSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.space12,
          AppTokens.space24,
          AppTokens.space12,
          AppTokens.space12,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: AppTokens.maxContentWidth,
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: LiquidGlassContainer(
            elevated: true,
            blurSigma: AppTokens.blurSigmaStrong,
            padding: const EdgeInsets.all(AppTokens.space20),
            child: BlocBuilder<PermissionsBloc, PermissionsState>(
              builder: (context, state) {
                final status = state.permissions;
                final steps = <_PermissionStepItem>[
                  _PermissionStepItem(
                    icon: Icons.bar_chart_rounded,
                    title: l10n.permissionsUsageTitle,
                    description: l10n.permissionsUsageDesc,
                    granted: status.usageStats,
                    onConfigure: () => context.read<PermissionsBloc>().add(
                      const PermissionSettingRequested(
                        AndroidPermissionType.usageStats,
                      ),
                    ),
                  ),
                  _PermissionStepItem(
                    icon: Icons.accessibility_new_rounded,
                    title: l10n.permissionsAccessibilityTitle,
                    description: l10n.permissionsAccessibilityDesc,
                    granted: status.accessibility,
                    onConfigure: () => context.read<PermissionsBloc>().add(
                      const PermissionSettingRequested(
                        AndroidPermissionType.accessibility,
                      ),
                    ),
                  ),
                  _PermissionStepItem(
                    icon: Icons.layers_outlined,
                    title: l10n.permissionsOverlayTitle,
                    description: l10n.permissionsOverlayDesc,
                    granted: status.overlay,
                    onConfigure: () => context.read<PermissionsBloc>().add(
                      const PermissionSettingRequested(
                        AndroidPermissionType.overlay,
                      ),
                    ),
                  ),
                  _PermissionStepItem(
                    icon: Icons.battery_charging_full_outlined,
                    title: l10n.permissionsBatteryTitle,
                    description: l10n.permissionsBatteryDesc,
                    granted: status.batteryOptimizationIgnored,
                    onConfigure: () => context.read<PermissionsBloc>().add(
                      const PermissionSettingRequested(
                        AndroidPermissionType.battery,
                      ),
                    ),
                  ),
                  _PermissionStepItem(
                    icon: Icons.videocam_outlined,
                    title: l10n.permissionsCameraTitle,
                    description: l10n.permissionsCameraDesc,
                    granted: status.camera && status.microphone,
                    onConfigure: () {
                      final bloc = context.read<PermissionsBloc>();
                      if (!status.camera) {
                        bloc.add(
                          const PermissionSettingRequested(
                            AndroidPermissionType.camera,
                          ),
                        );
                      } else {
                        bloc.add(
                          const PermissionSettingRequested(
                            AndroidPermissionType.microphone,
                          ),
                        );
                      }
                    },
                  ),
                  if (status.isXiaomiFamily)
                    _PermissionStepItem(
                      icon: Icons.bolt_rounded,
                      title: l10n.permissionsXiaomiTitle,
                      description: l10n.permissionsXiaomiDesc,
                      granted: false,
                      onConfigure: () => context.read<PermissionsBloc>().add(
                        const PermissionSettingRequested(
                          AndroidPermissionType.oemBackground,
                        ),
                      ),
                    ),
                ];

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: palette.divider,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusPill,
                          ),
                        ),
                        child: const SizedBox(width: 40.0, height: 4.0),
                      ),
                    ),
                    const SizedBox(height: AppTokens.space16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.permissionsSheetTitle,
                            style: textTheme.titleLarge,
                            textAlign: status.allGranted
                                ? TextAlign.start
                                : TextAlign.center,
                          ),
                        ),
                        if (status.allGranted) ...[
                          const SizedBox(width: AppTokens.space12),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: StatusPill(
                                label: l10n.permissionsAllGranted,
                                tone: StatusPillTone.onTrack,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppTokens.space16),
                    Flexible(
                      child: CustomScrollView(
                        shrinkWrap: true,
                        slivers: [
                          SliverList.separated(
                            itemCount: steps.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: AppTokens.space12),
                            itemBuilder: (context, index) =>
                                _PermissionStepTile(step: steps[index]),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTokens.space20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(
                              l10n.closeAction,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTokens.space12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => context.read<PermissionsBloc>().add(
                              const PermissionsStatusRequested(),
                            ),
                            child: Text(
                              l10n.permissionsRefresh,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

final class _PermissionStepItem {
  final IconData icon;
  final String title;
  final String description;
  final bool granted;
  final VoidCallback onConfigure;

  const _PermissionStepItem({
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.onConfigure,
  });
}

final class _PermissionStepTile extends StatelessWidget {
  final _PermissionStepItem step;

  const _PermissionStepTile({required this.step});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.subtleFill,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: palette.hairlineBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              step.icon,
              size: AppTokens.iconMd,
              color: step.granted ? palette.sageSuccess : palette.textPrimary,
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(step.title, style: textTheme.titleMedium),
                  const SizedBox(height: AppTokens.space4),
                  Text(step.description, style: textTheme.bodyMedium),
                ],
              ),
            ),
            const SizedBox(width: AppTokens.space8),
            if (step.granted)
              StatusPill(
                label: l10n.permissionsGranted,
                tone: StatusPillTone.onTrack,
              )
            else
              TextButton(
                onPressed: step.onConfigure,
                style: TextButton.styleFrom(
                  backgroundColor: palette.ctaBackground,
                  foregroundColor: palette.ctaForeground,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space12,
                    vertical: AppTokens.space8,
                  ),
                ),
                child: Text(l10n.permissionsConfigure),
              ),
          ],
        ),
      ),
    );
  }
}
