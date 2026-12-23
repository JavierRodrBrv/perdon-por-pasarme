import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/app/router/route_constants.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/floating_glass_dock.dart';
import 'package:perdon_por_pasarme/features/apology_gallery/presentation/pages/apology_gallery_page.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/presentation/pages/lockout_apology_page.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/lockout_trigger.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/pages/home_control_page.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/pages/rule_editor_page.dart';

final class AppRouter {
  static GoRouter create({
    required bool cloudConnected,
    GlobalKey<NavigatorState>? rootNavigatorKey,
  }) {
    final navKey = rootNavigatorKey ?? GlobalKey<NavigatorState>();

    return GoRouter(
      navigatorKey: navKey,
      initialLocation: RoutePaths.control,
      routes: <RouteBase>[
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return _AppShellScaffold(navigationShell: navigationShell);
          },
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: RoutePaths.control,
                  name: RouteNames.control,
                  pageBuilder: (context, state) => NoTransitionPage<void>(
                    key: state.pageKey,
                    child: HomeControlPage(cloudConnected: cloudConnected),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: RoutePaths.rules,
                  name: RouteNames.rules,
                  pageBuilder: (context, state) => NoTransitionPage<void>(
                    key: state.pageKey,
                    child: const RuleEditorPage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: RoutePaths.gallery,
                  name: RouteNames.gallery,
                  pageBuilder: (context, state) => NoTransitionPage<void>(
                    key: state.pageKey,
                    child: const ApologyGalleryPage(),
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          parentNavigatorKey: navKey,
          path: RoutePaths.lockout,
          name: RouteNames.lockout,
          builder: (context, state) {
            final trigger = _resolveLockoutTrigger(state);
            return LockoutApologyPage(trigger: trigger);
          },
        ),
      ],
    );
  }

  static LockoutTrigger _resolveLockoutTrigger(GoRouterState state) {
    final extra = state.extra;
    if (extra is LockoutTrigger) {
      return extra;
    }

    final params = state.uri.queryParameters;
    final packageName = params[LockoutQueryKeys.packageName] ?? '';
    final appLabel = params[LockoutQueryKeys.appLabel] ?? packageName;
    final rawMs = int.tryParse(params[LockoutQueryKeys.lockedUntilMs] ?? '');
    final lockedUntil = rawMs != null
        ? DateTime.fromMillisecondsSinceEpoch(rawMs)
        : DateTime.now().add(
            const Duration(days: MonitoredAppRule.defaultPunishmentDays),
          );

    return LockoutTrigger(
      packageName: packageName,
      appLabel: appLabel,
      lockedUntil: lockedUntil,
    );
  }
}

final class _AppShellScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const _AppShellScaffold({required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: AppColors.transparent,
      body: navigationShell,
      bottomNavigationBar: FloatingGlassDock(
        currentIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}
