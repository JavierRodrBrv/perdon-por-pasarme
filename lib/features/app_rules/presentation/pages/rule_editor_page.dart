import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/app/router/route_constants.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_text_styles.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/ambient_canvas.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/liquid_glass_container.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/status_pill.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/lockout_trigger.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/bloc/app_rules_bloc.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/widgets/app_icon_avatar.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/widgets/installed_app_picker_sheet.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';

final class RuleEditorPage extends StatelessWidget {
  static const int _sliderMinMinutes = 5;
  static const int _sliderMaxMinutes = 240;
  static const int _sliderMinuteDivisions = 47;
  static const int _sliderMinDays = 1;
  static const int _sliderMaxDays = 30;
  static const int _sliderDayDivisions = 29;

  const RuleEditorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return AmbientCanvas(
      child: SafeArea(
        bottom: false,
        child: BlocListener<AppRulesBloc, AppRulesState>(
          listenWhen: (previous, current) =>
              previous.feedbackType != current.feedbackType &&
              current.feedbackType != AppRulesFeedbackType.none,
          listener: (context, state) {
            final message = switch (state.feedbackType) {
              AppRulesFeedbackType.saved => l10n.ruleSavedFeedback,
              AppRulesFeedbackType.deleted => l10n.ruleDeletedFeedback,
              AppRulesFeedbackType.lockoutProtected =>
                l10n.ruleLockedCannotDelete,
              AppRulesFeedbackType.error =>
                state.errorMessage ?? l10n.genericError,
              AppRulesFeedbackType.none => '',
            };
            if (message.isNotEmpty) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(message)));
            }
            context.read<AppRulesBloc>().add(const AppRulesFeedbackCleared());
          },
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.maxContentWidth,
              ),
              child: BlocBuilder<AppRulesBloc, AppRulesState>(
                builder: (context, state) {
                  final now = DateTime.now();
                  final isLocked = state.isDraftLockedAt(now);
                  final isSaving = state.status == AppRulesStatus.saving;
                  final displayMinutes = state.draftDailyLimitMinutes.clamp(
                    _sliderMinMinutes,
                    _sliderMaxMinutes,
                  );
                  final displayDays = state.draftPunishmentDays.clamp(
                    _sliderMinDays,
                    _sliderMaxDays,
                  );
                  final displayAppName = state.hasDraftApp
                      ? state.draftAppLabel!
                      : l10n.ruleDefaultAppPlaceholder;

                  return CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppTokens.space20,
                          AppTokens.space16,
                          AppTokens.space20,
                          AppTokens.space16,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.ruleEditorTitle,
                                  style: textTheme.headlineMedium,
                                ),
                              ),
                              if (isLocked)
                                StatusPill(
                                  label: l10n.statusBlocked,
                                  tone: StatusPillTone.blocked,
                                ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.space20,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _AppSelectorCard(
                              appLabel: state.draftAppLabel,
                              iconBytes: state.iconForPackage(
                                state.draftPackageName,
                              ),
                              onTap: () async {
                                final picked =
                                    await InstalledAppPickerSheet.show(context);
                                if (picked != null && context.mounted) {
                                  context.read<AppRulesBloc>().add(
                                    AppRulesDraftAppSelected(picked),
                                  );
                                }
                              },
                            ),
                            const SizedBox(height: AppTokens.space16),
                            _SliderGlassCard(
                              title: l10n.ruleDailyLimitLabel,
                              valueText: l10n.ruleDailyLimitValue(
                                displayMinutes,
                              ),
                              value: displayMinutes.toDouble(),
                              min: _sliderMinMinutes.toDouble(),
                              max: _sliderMaxMinutes.toDouble(),
                              divisions: _sliderMinuteDivisions,
                              startCaption: l10n.ruleDailyLimitValue(
                                _sliderMinMinutes,
                              ),
                              centerCaption: l10n.ruleExampleThirtyMin,
                              endCaption: l10n.ruleDailyLimitValue(
                                _sliderMaxMinutes,
                              ),
                              onChanged: (rawValue) => context
                                  .read<AppRulesBloc>()
                                  .add(
                                    AppRulesDraftLimitChanged(rawValue.round()),
                                  ),
                            ),
                            const SizedBox(height: AppTokens.space16),
                            _SliderGlassCard(
                              title: l10n.rulePunishmentDaysLabel,
                              valueText: l10n.rulePunishmentDaysValue(
                                displayDays,
                              ),
                              value: displayDays.toDouble(),
                              min: _sliderMinDays.toDouble(),
                              max: _sliderMaxDays.toDouble(),
                              divisions: _sliderDayDivisions,
                              startCaption: l10n.ruleMinOneDay,
                              centerCaption: l10n.ruleExampleThreeDays,
                              endCaption: l10n.rulePunishmentDaysValue(
                                _sliderMaxDays,
                              ),
                              onChanged: (rawValue) => context
                                  .read<AppRulesBloc>()
                                  .add(
                                    AppRulesDraftPunishmentDaysChanged(
                                      rawValue.round(),
                                    ),
                                  ),
                            ),
                            const SizedBox(height: AppTokens.space16),
                            _ContractSummaryCard(
                              title: l10n.ruleContractTitle,
                              body: l10n.ruleContractBody(
                                displayMinutes,
                                displayAppName,
                                displayDays,
                              ),
                            ),
                            const SizedBox(height: AppTokens.space20),
                            FilledButton(
                              onPressed: isSaving
                                  ? null
                                  : () => _onSavePressed(context, state),
                              child: isSaving
                                  ? SizedBox(
                                      width: 20.0,
                                      height: 20.0,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.0,
                                        color: palette.ctaForeground,
                                      ),
                                    )
                                  : Text(l10n.ruleSaveAction),
                            ),
                            const SizedBox(height: AppTokens.space12),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _onSimulateLockoutPressed(context, state),
                              icon: Icon(
                                Icons.videocam_outlined,
                                size: AppTokens.iconSm,
                                color: palette.vermilionText,
                              ),
                              label: Text(l10n.ruleSimulateLockoutAction),
                            ),
                            if (state.editingExistingRule &&
                                state.draftPackageName != null) ...[
                              const SizedBox(height: AppTokens.space12),
                              if (isLocked)
                                LiquidGlassContainer(
                                  borderRadius: AppTokens.radiusMd,
                                  padding: const EdgeInsets.all(
                                    AppTokens.space12,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.lock_outline_rounded,
                                        size: AppTokens.iconSm,
                                        color: palette.vermilionRec,
                                      ),
                                      const SizedBox(width: AppTokens.space12),
                                      Expanded(
                                        child: Text(
                                          l10n.ruleLockedCannotDelete,
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: palette.vermilionText,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                TextButton.icon(
                                  onPressed: isSaving
                                      ? null
                                      : () => context.read<AppRulesBloc>().add(
                                          AppRulesDeleted(
                                            state.draftPackageName!,
                                          ),
                                        ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: palette.vermilionText,
                                  ),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: AppTokens.iconSm,
                                  ),
                                  label: Text(l10n.ruleDeleteAction),
                                ),
                            ],
                          ]),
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
    );
  }

  void _onSavePressed(BuildContext context, AppRulesState state) {
    final l10n = AppLocalizations.of(context);
    if (!state.hasDraftApp) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.ruleSelectAppRequired)));
      return;
    }
    context.read<AppRulesBloc>().add(const AppRulesSaved());
  }

  void _onSimulateLockoutPressed(BuildContext context, AppRulesState state) {
    final l10n = AppLocalizations.of(context);
    if (!state.hasDraftApp) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.ruleSelectAppRequired)));
      return;
    }

    if (state.editingExistingRule) {
      context.read<AppRulesBloc>().add(
        AppRulesManualLockoutTriggered(state.draftPackageName!),
      );
      return;
    }

    final trigger = LockoutTrigger(
      packageName: state.draftPackageName!,
      appLabel: state.draftAppLabel!,
      lockedUntil: DateTime.now().add(
        Duration(days: state.draftPunishmentDays),
      ),
    );
    context.push(RoutePaths.lockout, extra: trigger);
  }
}

final class _AppSelectorCard extends StatelessWidget {
  final String? appLabel;
  final Uint8List? iconBytes;
  final VoidCallback onTap;

  const _AppSelectorCard({
    required this.appLabel,
    required this.iconBytes,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final hasApp = (appLabel?.trim().isNotEmpty ?? false);

    return LiquidGlassContainer(
      onTap: onTap,
      elevated: true,
      borderRadius: AppTokens.radiusMd,
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Row(
        children: [
          if (hasApp)
            AppIconAvatar(
              appLabel: appLabel!,
              iconBytes: iconBytes,
            )
          else
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.subtleFill,
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                border: Border.all(color: palette.hairlineBorder),
              ),
              child: SizedBox(
                width: 44.0,
                height: 44.0,
                child: Icon(
                  Icons.apps_rounded,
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
                  hasApp ? appLabel! : l10n.ruleSelectApp,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (!hasApp) ...[
                  const SizedBox(height: AppTokens.space4 - 2.0),
                  Text(
                    l10n.ruleSelectAppHint,
                    style: textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppTokens.space8),
          Icon(
            Icons.unfold_more_rounded,
            size: AppTokens.iconMd,
            color: palette.textSecondary,
          ),
        ],
      ),
    );
  }
}

final class _SliderGlassCard extends StatelessWidget {
  final String title;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String startCaption;
  final String centerCaption;
  final String endCaption;
  final ValueChanged<double> onChanged;

  const _SliderGlassCard({
    required this.title,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.startCaption,
    required this.centerCaption,
    required this.endCaption,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return LiquidGlassContainer(
      borderRadius: AppTokens.radiusMd,
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: textTheme.titleMedium)),
              Text(
                valueText,
                style: AppTextStyles.tabularCounter(palette.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  startCaption,
                  style: textTheme.labelSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppTokens.space4),
              Flexible(
                child: Text(
                  centerCaption,
                  style: textTheme.labelSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppTokens.space4),
              Flexible(
                child: Text(
                  endCaption,
                  style: textTheme.labelSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

final class _ContractSummaryCard extends StatelessWidget {
  final String title;
  final String body;

  const _ContractSummaryCard({
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return LiquidGlassContainer(
      borderRadius: AppTokens.radiusMd,
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.description_outlined,
                size: AppTokens.iconSm,
                color: palette.textSecondary,
              ),
              const SizedBox(width: AppTokens.space8),
              Text(title, style: textTheme.labelLarge),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          Text(body, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}
