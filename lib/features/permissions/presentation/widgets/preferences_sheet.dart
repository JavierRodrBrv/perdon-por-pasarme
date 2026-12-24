import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/app/injection.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';
import 'package:perdon_por_pasarme/core/design_system/theme_cubit.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/liquid_glass_container.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/bloc/permissions_bloc.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/widgets/permissions_sheet.dart';
import 'package:perdon_por_pasarme/features/updates/domain/repositories/app_update_repository.dart';
import 'package:perdon_por_pasarme/features/updates/presentation/widgets/app_update_dialog.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';

final class PreferencesSheet extends StatelessWidget {
  final bool cloudConnected;

  const PreferencesSheet({
    required this.cloudConnected,
    super.key,
  });

  static Future<void> show(
    BuildContext context, {
    required bool cloudConnected,
  }) {
    final themeCubit = context.read<ThemeCubit>();
    final permissionsBloc = context.read<PermissionsBloc>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.transparent,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>.value(value: themeCubit),
          BlocProvider<PermissionsBloc>.value(value: permissionsBloc),
        ],
        child: PreferencesSheet(cloudConnected: cloudConnected),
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
          AppTokens.space16,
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
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.divider,
                      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                    ),
                    child: const SizedBox(width: 40.0, height: 4.0),
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                Text(l10n.preferencesTitle, style: textTheme.titleLarge),
                const SizedBox(height: AppTokens.space20),
                Text(l10n.themeSectionLabel, style: textTheme.labelLarge),
                const SizedBox(height: AppTokens.space8),
                BlocBuilder<ThemeCubit, ThemeMode>(
                  builder: (context, currentMode) {
                    return _ThemeSegmentedSelector(
                      currentMode: currentMode,
                      onChanged: (mode) =>
                          context.read<ThemeCubit>().setThemeMode(mode),
                    );
                  },
                ),
                const SizedBox(height: AppTokens.space8),
                Text(l10n.themeHelper, style: textTheme.bodyMedium),
                const SizedBox(height: AppTokens.space20),
                OutlinedButton.icon(
                  onPressed: () {
                    final permissionsBloc = context.read<PermissionsBloc>();
                    final navigator = Navigator.of(context);
                    navigator.pop();
                    showModalBottomSheet<void>(
                      context: navigator.context,
                      isScrollControlled: true,
                      backgroundColor: AppColors.transparent,
                      builder: (_) => BlocProvider<PermissionsBloc>.value(
                        value: permissionsBloc,
                        child: const PermissionsSheet(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.shield_outlined, size: AppTokens.iconSm),
                  label: Text(l10n.permissionsOpenShield),
                ),
                const SizedBox(height: AppTokens.space12),
                const _ManualUpdateCheckButton(),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _ManualUpdateCheckButton extends StatefulWidget {
  const _ManualUpdateCheckButton();

  @override
  State<_ManualUpdateCheckButton> createState() =>
      _ManualUpdateCheckButtonState();
}

final class _ManualUpdateCheckButtonState
    extends State<_ManualUpdateCheckButton> {
  bool _checking = false;

  Future<void> _onCheckPressed() async {
    if (_checking || !sl.isRegistered<AppUpdateRepository>()) {
      return;
    }
    setState(() => _checking = true);
    final repo = sl<AppUpdateRepository>();
    final result = await repo.checkForUpdate(ignoreDismissed: true);
    if (!mounted) {
      return;
    }
    setState(() => _checking = false);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    await result.fold(
      (_) async {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.genericError)));
      },
      (info) async {
        if (info == null) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.updateUpToDate)));
          return;
        }
        await showAppUpdateDialog(context, info: info, repository: repo);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return OutlinedButton.icon(
      onPressed: _checking ? null : () => unawaited(_onCheckPressed()),
      icon: _checking
          ? SizedBox(
              width: 16.0,
              height: 16.0,
              child: CircularProgressIndicator(
                strokeWidth: 2.0,
                color: palette.textPrimary,
              ),
            )
          : const Icon(Icons.system_update_rounded, size: AppTokens.iconSm),
      label: Text(
        _checking ? l10n.updateChecking : l10n.updateCheckAction,
        textAlign: TextAlign.center,
      ),
    );
  }
}

final class _ThemeSegmentedSelector extends StatelessWidget {
  final ThemeMode currentMode;
  final ValueChanged<ThemeMode> onChanged;

  const _ThemeSegmentedSelector({
    required this.currentMode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    final options = <(ThemeMode, String, IconData)>[
      (ThemeMode.system, l10n.themeSystem, Icons.brightness_auto_outlined),
      (ThemeMode.light, l10n.themeLight, Icons.light_mode_outlined),
      (ThemeMode.dark, l10n.themeDark, Icons.dark_mode_outlined),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.subtleFill,
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
        border: Border.all(color: palette.hairlineBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space4),
        child: Row(
          children: [
            for (final (mode, label, icon) in options)
              Expanded(
                child: Material(
                  color: AppColors.transparent,
                  child: InkWell(
                    onTap: () => onChanged(mode),
                    borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                    child: AnimatedContainer(
                      duration: AppTokens.motionFast,
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppTokens.space12 - 2.0,
                        horizontal: AppTokens.space8,
                      ),
                      decoration: BoxDecoration(
                        color: currentMode == mode
                            ? palette.ctaBackground
                            : AppColors.transparent,
                        borderRadius: BorderRadius.circular(
                          AppTokens.radiusPill,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            icon,
                            size: AppTokens.iconSm - 2.0,
                            color: currentMode == mode
                                ? palette.ctaForeground
                                : palette.textPrimary.withValues(alpha: 0.88),
                          ),
                          const SizedBox(width: AppTokens.space4 + 2.0),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: currentMode == mode
                                          ? palette.ctaForeground
                                          : palette.textPrimary.withValues(
                                              alpha: 0.88,
                                            ),
                                      fontWeight: currentMode == mode
                                          ? FontWeight.w600
                                          : FontWeight.w500,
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
}
