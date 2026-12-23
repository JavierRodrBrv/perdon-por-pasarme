import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_text_styles.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/liquid_glass_container.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/status_pill.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';

final class AppRuleCard extends StatelessWidget {
  final MonitoredAppRule rule;
  final DateTime now;
  final VoidCallback onTap;

  const AppRuleCard({
    required this.rule,
    required this.now,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final status = rule.statusAt(now);
    final isLocked = status == AppRuleStatus.locked;

    final (pillLabel, pillTone, barColor) = switch (status) {
      AppRuleStatus.locked => (
        l10n.statusBlocked,
        StatusPillTone.blocked,
        palette.vermilionRec,
      ),
      AppRuleStatus.warning => (
        l10n.statusWarning,
        StatusPillTone.warning,
        palette.amberWarning,
      ),
      AppRuleStatus.onTrack => (
        l10n.statusOnTrack,
        StatusPillTone.onTrack,
        palette.sageSuccess,
      ),
    };

    final trailingMetric = isLocked
        ? _formatRemainingLockout(l10n, rule.remainingLockoutAt(now))
        : l10n.cardRemainingMinutes(
            rule.usedTodayMinutes,
            rule.dailyLimitMinutes,
          );

    return LiquidGlassContainer(
      onTap: onTap,
      borderRadius: AppTokens.radiusMd,
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _AppMonogramBadge(
                appLabel: rule.appLabel,
                locked: isLocked,
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rule.appLabel,
                      style: textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppTokens.space4 - 2.0),
                    Text(
                      l10n.cardLimitPunishment(
                        rule.dailyLimitMinutes,
                        rule.punishmentDays,
                      ),
                      style: textTheme.bodyMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              StatusPill(label: pillLabel, tone: pillTone),
            ],
          ),
          const SizedBox(height: AppTokens.space16),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                  child: LinearProgressIndicator(
                    value: isLocked ? 1.0 : rule.usageProgress,
                    minHeight: 6.0,
                    backgroundColor: palette.trackNeutral,
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Text(
                trailingMetric,
                style: AppTextStyles.tabularBody(
                  isLocked ? palette.vermilionText : palette.textPrimary,
                ),
              ),
            ],
          ),
          if (isLocked) ...[
            const SizedBox(height: AppTokens.space12),
            Row(
              children: [
                Icon(
                  Icons.videocam_outlined,
                  size: AppTokens.iconSm - 2.0,
                  color: palette.vermilionText,
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Text(
                    l10n.cardBlockedHint,
                    style: textTheme.labelMedium?.copyWith(
                      color: palette.vermilionText,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _formatRemainingLockout(AppLocalizations l10n, Duration remaining) {
    final days = remaining.inDays;
    final hours = remaining.inHours.remainder(24);
    if (days > 0) {
      return l10n.cardBlockedDuration(days, hours);
    }
    final minutes = remaining.inMinutes.remainder(60);
    return l10n.cardBlockedHoursOnly(hours, minutes);
  }
}

final class _AppMonogramBadge extends StatelessWidget {
  final String appLabel;
  final bool locked;

  const _AppMonogramBadge({
    required this.appLabel,
    required this.locked,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final initial = appLabel.trim().isEmpty
        ? '?'
        : appLabel.trim().substring(0, 1).toUpperCase();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: locked ? palette.vermilionTint : palette.subtleFill,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(
          color: locked ? palette.vermilionRec : palette.hairlineBorder,
        ),
      ),
      child: SizedBox(
        width: 44.0,
        height: 44.0,
        child: Center(
          child: locked
              ? Icon(
                  Icons.lock_outline_rounded,
                  size: AppTokens.iconMd - 2.0,
                  color: palette.vermilionRec,
                )
              : Text(
                  initial,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
        ),
      ),
    );
  }
}
