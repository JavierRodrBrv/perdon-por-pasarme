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
import 'package:perdon_por_pasarme/features/apology_gallery/presentation/bloc/apology_gallery_bloc.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/lockout_trigger.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/bloc/app_rules_bloc.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/widgets/app_rule_card.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/widgets/discipline_ring.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/bloc/permissions_bloc.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/widgets/permissions_banner.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/widgets/permissions_sheet.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/widgets/preferences_sheet.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';

final class HomeControlPage extends StatelessWidget {
  final bool cloudConnected;

  const HomeControlPage({
    required this.cloudConnected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return AmbientCanvas(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: palette.ctaBackground,
          onRefresh: () async {
            context.read<AppRulesBloc>().add(const AppRulesSynced());
            context.read<PermissionsBloc>().add(
              const PermissionsStatusRequested(),
            );
            context.read<ApologyGalleryBloc>().add(
              const ApologyGalleryLoaded(),
            );
          },
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.maxContentWidth,
              ),
              child: BlocBuilder<AppRulesBloc, AppRulesState>(
                builder: (context, rulesState) {
                  final now = DateTime.now();
                  final rules = rulesState.rules;
                  final lockedCount = rules
                      .where((rule) => rule.isLockedAt(now))
                      .length;
                  final onTrackCount = rules.length - lockedCount;
                  final disciplineRatio = rules.isEmpty
                      ? 1.0
                      : onTrackCount / rules.length;

                  return CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppTokens.space20,
                          AppTokens.space16,
                          AppTokens.space20,
                          AppTokens.space12,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: _HomeTopBar(
                            onPreferencesTap: () => PreferencesSheet.show(
                              context,
                              cloudConnected: cloudConnected,
                            ),
                            onAddRuleTap: () {
                              context.read<AppRulesBloc>().add(
                                const AppRulesDraftInitialized(),
                              );
                              context.go(RoutePaths.rules);
                            },
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.space20,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: BlocBuilder<ApologyGalleryBloc, ApologyGalleryState>(
                            builder: (context, galleryState) {
                              return _DisciplineHeroCard(
                                totalMonitored: rules.length,
                                lockedCount: lockedCount,
                                apologiesCount: galleryState.records.length,
                                disciplineRatio: disciplineRatio,
                              );
                            },
                          ),
                        ),
                      ),
                      BlocBuilder<PermissionsBloc, PermissionsState>(
                        builder: (context, permState) {
                          if (permState.permissions.allGranted) {
                            return const SliverToBoxAdapter(
                              child: SizedBox(height: AppTokens.space20),
                            );
                          }
                          return SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              AppTokens.space20,
                              AppTokens.space16,
                              AppTokens.space20,
                              AppTokens.space20,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: PermissionsBanner(
                                missingCount: permState.permissions.missingCount,
                                onTap: () => PermissionsSheet.show(context),
                              ),
                            ),
                          );
                        },
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppTokens.space20,
                          0.0,
                          AppTokens.space20,
                          AppTokens.space12,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.homeSupervisedApps,
                                  style: textTheme.titleLarge,
                                ),
                              ),
                              if (rules.isNotEmpty)
                                IconButton(
                                  tooltip: l10n.homeSyncTooltip,
                                  onPressed: () => context
                                      .read<AppRulesBloc>()
                                      .add(const AppRulesSynced()),
                                  icon: Icon(
                                    Icons.refresh_rounded,
                                    size: AppTokens.iconMd - 2.0,
                                    color: palette.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (rulesState.status == AppRulesStatus.loading &&
                          rules.isEmpty)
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
                      else if (rules.isEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space20,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: _EmptyRulesCard(
                              onAddFirstApp: () {
                                context.read<AppRulesBloc>().add(
                                  const AppRulesDraftInitialized(),
                                );
                                context.go(RoutePaths.rules);
                              },
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space20,
                          ),
                          sliver: SliverList.separated(
                            itemCount: rules.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: AppTokens.space12),
                            itemBuilder: (context, index) {
                              final rule = rules[index];
                              return AppRuleCard(
                                rule: rule,
                                now: now,
                                iconBytes: rulesState.iconForPackage(
                                  rule.packageName,
                                ),
                                onTap: () => _handleRuleTap(context, rule, now),
                              );
                            },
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

  void _handleRuleTap(
    BuildContext context,
    MonitoredAppRule rule,
    DateTime now,
  ) {
    if (rule.isLockedAt(now)) {
      final trigger = LockoutTrigger(
        packageName: rule.packageName,
        appLabel: rule.appLabel,
        lockedUntil:
            rule.lockedUntil ?? now.add(Duration(days: rule.punishmentDays)),
      );
      context.push(RoutePaths.lockout, extra: trigger);
      return;
    }

    context.read<AppRulesBloc>().add(AppRulesDraftInitialized(rule: rule));
    context.go(RoutePaths.rules);
  }
}

final class _HomeTopBar extends StatelessWidget {
  final VoidCallback onPreferencesTap;
  final VoidCallback onAddRuleTap;

  const _HomeTopBar({
    required this.onPreferencesTap,
    required this.onAddRuleTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.appTitle, style: textTheme.headlineMedium),
              const SizedBox(height: AppTokens.space4 - 2.0),
              Text(l10n.homeGreeting, style: textTheme.bodyMedium),
            ],
          ),
        ),
        _GlassIconAction(
          icon: Icons.contrast_rounded,
          tooltip: l10n.preferencesTitle,
          onTap: onPreferencesTap,
        ),
        const SizedBox(width: AppTokens.space8),
        _GlassIconAction(
          icon: Icons.add_rounded,
          tooltip: l10n.homeAddRuleTooltip,
          highlighted: true,
          onTap: onAddRuleTap,
          highlightedBackground: palette.ctaBackground,
          highlightedForeground: palette.ctaForeground,
        ),
      ],
    );
  }
}

final class _GlassIconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool highlighted;
  final Color? highlightedBackground;
  final Color? highlightedForeground;

  const _GlassIconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.highlighted = false,
    this.highlightedBackground,
    this.highlightedForeground,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    if (highlighted) {
      return Tooltip(
        message: tooltip,
        child: Material(
          color: highlightedBackground ?? palette.ctaBackground,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 44.0,
              height: 44.0,
              child: Icon(
                icon,
                size: AppTokens.iconMd,
                color: highlightedForeground ?? palette.ctaForeground,
              ),
            ),
          ),
        ),
      );
    }

    return Tooltip(
      message: tooltip,
      child: LiquidGlassContainer(
        onTap: onTap,
        borderRadius: AppTokens.radiusPill,
        padding: EdgeInsets.zero,
        child: SizedBox(
          width: 44.0,
          height: 44.0,
          child: Icon(
            icon,
            size: AppTokens.iconMd - 2.0,
            color: palette.textPrimary,
          ),
        ),
      ),
    );
  }
}

final class _DisciplineHeroCard extends StatelessWidget {
  final int totalMonitored;
  final int lockedCount;
  final int apologiesCount;
  final double disciplineRatio;

  const _DisciplineHeroCard({
    required this.totalMonitored,
    required this.lockedCount,
    required this.apologiesCount,
    required this.disciplineRatio,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final percentage = (disciplineRatio * 100).round();
    final ringColor = lockedCount > 0
        ? palette.vermilionRec
        : palette.sageSuccess;

    return LiquidGlassContainer(
      elevated: true,
      padding: const EdgeInsets.all(AppTokens.space20),
      child: Row(
        children: [
          DisciplineRing(
            progress: disciplineRatio,
            centerValue: '$percentage%',
            centerCaption: l10n.homeDisciplineLabel,
            activeColor: ringColor,
          ),
          const SizedBox(width: AppTokens.space20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusPill(
                  label: l10n.homeLockedCount(lockedCount),
                  tone: lockedCount > 0
                      ? StatusPillTone.blocked
                      : StatusPillTone.onTrack,
                ),
                const SizedBox(height: AppTokens.space12),
                Text(
                  l10n.homeMonitoredCount(totalMonitored),
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppTokens.space8),
                Divider(color: palette.divider),
                const SizedBox(height: AppTokens.space8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.homeApologiesThisMonth,
                        style: textTheme.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppTokens.space8),
                    Text(
                      l10n.homeVideosCount(apologiesCount),
                      style: AppTextStyles.tabularBody(palette.textPrimary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _EmptyRulesCard extends StatelessWidget {
  final VoidCallback onAddFirstApp;

  const _EmptyRulesCard({required this.onAddFirstApp});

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
                Icons.shield_outlined,
                size: AppTokens.iconLg,
                color: palette.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          Text(
            l10n.homeEmptyTitle,
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            l10n.homeEmptySubtitle,
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTokens.space20),
          FilledButton.icon(
            onPressed: onAddFirstApp,
            icon: const Icon(Icons.add_rounded, size: AppTokens.iconSm),
            label: Text(l10n.homeAddFirstApp),
          ),
        ],
      ),
    );
  }
}
