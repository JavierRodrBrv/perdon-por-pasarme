import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/app/injection.dart';
import 'package:perdon_por_pasarme/app/router/app_router.dart';
import 'package:perdon_por_pasarme/app/router/route_constants.dart';
import 'package:perdon_por_pasarme/core/design_system/app_theme.dart';
import 'package:perdon_por_pasarme/core/design_system/theme_cubit.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/perdon_animated_splash.dart';
import 'package:perdon_por_pasarme/features/apology_gallery/presentation/bloc/apology_gallery_bloc.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/presentation/bloc/apology_recorder_bloc.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/datasources/app_rules_firebase_data_source.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/bloc/app_rules_bloc.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/bloc/permissions_bloc.dart';
import 'package:perdon_por_pasarme/features/updates/domain/repositories/app_update_repository.dart';
import 'package:perdon_por_pasarme/features/updates/presentation/widgets/app_update_dialog.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';

final class PerdonPorPasarmeApp extends StatefulWidget {
  const PerdonPorPasarmeApp({super.key});

  @override
  State<PerdonPorPasarmeApp> createState() => _PerdonPorPasarmeAppState();
}

final class _PerdonPorPasarmeAppState extends State<PerdonPorPasarmeApp>
    with WidgetsBindingObserver {
  late final ThemeCubit _themeCubit;
  late final PermissionsBloc _permissionsBloc;
  late final AppRulesBloc _appRulesBloc;
  late final ApologyRecorderBloc _apologyRecorderBloc;
  late final ApologyGalleryBloc _apologyGalleryBloc;
  late final GoRouter _router;
  bool _showSplash = true;
  bool _updateChecked = false;

  Future<void> _checkForUpdatesSilently() async {
    if (_updateChecked || !sl.isRegistered<AppUpdateRepository>()) {
      return;
    }
    _updateChecked = true;
    final repo = sl<AppUpdateRepository>();
    final result = await repo.checkForUpdate();
    if (!mounted) {
      return;
    }
    final info = result.valueOrNull;
    if (info == null) {
      return;
    }
    final navContext = _router.routerDelegate.navigatorKey.currentContext;
    if (navContext == null || !navContext.mounted) {
      return;
    }
    await showAppUpdateDialog(navContext, info: info, repository: repo);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _themeCubit = sl<ThemeCubit>();
    _permissionsBloc = sl<PermissionsBloc>()
      ..add(const PermissionsStatusRequested());
    _appRulesBloc = sl<AppRulesBloc>()
      ..add(const AppRulesLoaded())
      ..add(const AppRulesSynced())
      ..add(const AppRulesInstalledAppsRequested())
      ..add(const AppRulesPendingLockoutChecked());
    _apologyRecorderBloc = sl<ApologyRecorderBloc>();
    _apologyGalleryBloc = sl<ApologyGalleryBloc>()
      ..add(const ApologyGalleryLoaded());

    final cloudConnected = sl<AppRulesFirebaseDataSource>().isAvailable;
    _router = AppRouter.create(cloudConnected: cloudConnected);
  }

  bool get _isLockoutRouteOpen => _router.routerDelegate.currentConfiguration.matches
      .any((match) => match.matchedLocation == RoutePaths.lockout);

  /// Leaving the app must not keep a stale lockout screen on top of the stack:
  /// the next attempt always re-enters cleanly through the lockout intent.
  void _dismissStaleLockoutRoute() {
    final phase = _apologyRecorderBloc.state.phase;
    final isCapturing = phase == ApologyRecorderPhase.preparing ||
        phase == ApologyRecorderPhase.recording ||
        phase == ApologyRecorderPhase.saving;
    if (!_isLockoutRouteOpen || isCapturing) {
      return;
    }
    _apologyRecorderBloc.add(const ApologyRecorderReset());
    _router.go(RoutePaths.control);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _dismissStaleLockoutRoute();
    }
    if (state == AppLifecycleState.resumed) {
      _permissionsBloc.add(const PermissionsStatusRequested());
      _appRulesBloc
        ..add(const AppRulesSynced())
        ..add(const AppRulesPendingLockoutChecked());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    _permissionsBloc.close();
    _appRulesBloc.close();
    _apologyRecorderBloc.close();
    _apologyGalleryBloc.close();
    _themeCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>.value(value: _themeCubit),
        BlocProvider<PermissionsBloc>.value(value: _permissionsBloc),
        BlocProvider<AppRulesBloc>.value(value: _appRulesBloc),
        BlocProvider<ApologyRecorderBloc>.value(value: _apologyRecorderBloc),
        BlocProvider<ApologyGalleryBloc>.value(value: _apologyGalleryBloc),
      ],
      child: BlocListener<AppRulesBloc, AppRulesState>(
        listenWhen: (previous, current) =>
            previous.pendingLockoutTrigger != current.pendingLockoutTrigger &&
            current.pendingLockoutTrigger != null,
        listener: (context, state) {
          final trigger = state.pendingLockoutTrigger;
          if (trigger == null) {
            return;
          }
          if (_showSplash) {
            setState(() => _showSplash = false);
          }
          _appRulesBloc.add(const AppRulesLockoutHandled());
          if (!_isLockoutRouteOpen) {
            _router.push(RoutePaths.lockout, extra: trigger);
          }
        },
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) {
            return MaterialApp.router(
              debugShowCheckedModeBanner: false,
              onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: _router,
              builder: (context, child) {
                return Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    ?child,
                    if (_showSplash)
                      PerdonAnimatedSplashOverlay(
                        onFinished: () {
                          if (mounted) {
                            setState(() => _showSplash = false);
                            unawaited(_checkForUpdatesSilently());
                          }
                        },
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
