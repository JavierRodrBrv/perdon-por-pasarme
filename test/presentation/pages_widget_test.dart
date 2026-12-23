import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_theme.dart';
import 'package:perdon_por_pasarme/core/design_system/theme_cubit.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/floating_glass_dock.dart';
import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/features/apology_gallery/presentation/bloc/apology_gallery_bloc.dart';
import 'package:perdon_por_pasarme/features/apology_gallery/presentation/pages/apology_gallery_page.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/repositories/apology_repository.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/get_apology_records_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/retry_apology_sync_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/save_apology_record_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/presentation/bloc/apology_recorder_bloc.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/presentation/pages/lockout_apology_page.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/installed_app.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/lockout_trigger.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/repositories/app_rules_repository.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/delete_app_rule_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/get_installed_apps_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/get_monitored_rules_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/save_app_rule_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/sync_usage_and_lockouts_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/trigger_manual_lockout_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/bloc/app_rules_bloc.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/pages/home_control_page.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/pages/rule_editor_page.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/entities/android_permissions_status.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/repositories/permissions_repository.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/usecases/get_permissions_status_usecase.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/usecases/open_permission_settings_usecase.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/bloc/permissions_bloc.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/widgets/permissions_sheet.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/widgets/preferences_sheet.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _MockAppRulesRepository extends Mock implements AppRulesRepository {}

final class _MockApologyRepository extends Mock implements ApologyRepository {}

final class _MockPermissionsRepository extends Mock
    implements PermissionsRepository {}

void main() {
  late _MockAppRulesRepository appRulesRepo;
  late _MockApologyRepository apologyRepo;
  late _MockPermissionsRepository permissionsRepo;
  late SharedPreferences prefs;

  void setMobileViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  setUpAll(() {
    registerFallbackValue(
      MonitoredAppRule(
        packageName: 'com.instagram.android',
        appLabel: 'Instagram',
        createdAt: DateTime(2026, 6, 15),
      ),
    );
    registerFallbackValue(
      ApologyVideoRecord(
        id: 'fallback',
        packageName: 'com.instagram.android',
        appLabel: 'Instagram',
        localFilePath: '/tmp/a.mp4',
        daysRemainingAtAttempt: 3,
        createdAt: DateTime(2026, 6, 15),
      ),
    );
    registerFallbackValue(AndroidPermissionType.usageStats);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    appRulesRepo = _MockAppRulesRepository();
    apologyRepo = _MockApologyRepository();
    permissionsRepo = _MockPermissionsRepository();

    when(() => appRulesRepo.watchLockoutTriggers()).thenAnswer(
      (_) => const Stream<LockoutTrigger>.empty(),
    );
    when(() => appRulesRepo.getRules()).thenAnswer(
      (_) async => const Success<List<MonitoredAppRule>, Failure>([]),
    );
    when(() => appRulesRepo.syncUsageAndEvaluateLockouts()).thenAnswer(
      (_) async => const Success<List<MonitoredAppRule>, Failure>([]),
    );
    when(() => appRulesRepo.getInstalledApps()).thenAnswer(
      (_) async => const Success<List<InstalledApp>, Failure>([
        InstalledApp(
          packageName: 'com.instagram.android',
          appLabel: 'Instagram',
        ),
        InstalledApp(
          packageName: 'com.zhiliaoapp.musically',
          appLabel: 'TikTok',
        ),
      ]),
    );
    when(() => appRulesRepo.saveRule(any())).thenAnswer((invocation) async {
      final rule = invocation.positionalArguments.first as MonitoredAppRule;
      return Success<MonitoredAppRule, Failure>(rule);
    });
    when(() => apologyRepo.getRecords()).thenAnswer(
      (_) async => const Success<List<ApologyVideoRecord>, Failure>([]),
    );
    when(() => apologyRepo.saveRecord(any())).thenAnswer((invocation) async {
      final rec = invocation.positionalArguments.first as ApologyVideoRecord;
      return Success<ApologyVideoRecord, Failure>(rec);
    });
    when(() => apologyRepo.retryPendingSync()).thenAnswer(
      (_) async => const Success<int, Failure>(1),
    );
    when(() => permissionsRepo.getStatus()).thenAnswer(
      (_) async => const Success<AndroidPermissionsStatus, Failure>(
        AndroidPermissionsStatus.allDenied(),
      ),
    );
    when(() => permissionsRepo.openPermissionSettings(any())).thenAnswer(
      (_) async => const Success<void, Failure>(null),
    );
  });

  AppRulesBloc createAppRulesBloc() => AppRulesBloc(
    getMonitoredRules: GetMonitoredRulesUseCase(appRulesRepo),
    saveAppRule: SaveAppRuleUseCase(appRulesRepo),
    deleteAppRule: DeleteAppRuleUseCase(appRulesRepo),
    getInstalledApps: GetInstalledAppsUseCase(appRulesRepo),
    syncUsageAndLockouts: SyncUsageAndLockoutsUseCase(appRulesRepo),
    triggerManualLockout: TriggerManualLockoutUseCase(appRulesRepo),
    repository: appRulesRepo,
  );

  ApologyRecorderBloc createRecorderBloc() => ApologyRecorderBloc(
    saveApologyRecord: SaveApologyRecordUseCase(apologyRepo),
  );

  ApologyGalleryBloc createGalleryBloc() => ApologyGalleryBloc(
    getApologyRecords: GetApologyRecordsUseCase(apologyRepo),
    retryApologySync: RetryApologySyncUseCase(apologyRepo),
  );

  PermissionsBloc createPermissionsBloc() => PermissionsBloc(
    getPermissionsStatus: GetPermissionsStatusUseCase(permissionsRepo),
    openPermissionSettings: OpenPermissionSettingsUseCase(permissionsRepo),
  );

  Widget wrapPage({
    required Widget child,
    ThemeMode themeMode = ThemeMode.light,
    ThemeCubit? themeCubit,
    AppRulesBloc? appRulesBloc,
    ApologyRecorderBloc? recorderBloc,
    ApologyGalleryBloc? galleryBloc,
    PermissionsBloc? permissionsBloc,
  }) {
    final tCubit = themeCubit ?? ThemeCubit(prefs);
    final rBloc = appRulesBloc ?? createAppRulesBloc();
    final recBloc = recorderBloc ?? createRecorderBloc();
    final gBloc = galleryBloc ?? createGalleryBloc();
    final pBloc = permissionsBloc ?? createPermissionsBloc();

    addTearDown(() async {
      await tCubit.close();
      await rBloc.close();
      await recBloc.close();
      await gBloc.close();
      await pBloc.close();
    });

    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>.value(value: tCubit),
        BlocProvider<AppRulesBloc>.value(value: rBloc),
        BlocProvider<ApologyRecorderBloc>.value(value: recBloc),
        BlocProvider<ApologyGalleryBloc>.value(value: gBloc),
        BlocProvider<PermissionsBloc>.value(value: pBloc),
      ],
      child: MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: Scaffold(body: child),
      ),
    );
  }

  group('HomeControlPage in Porcelain Light & Obsidian Dark', () {
    testWidgets('renders Porcelain Light palette, discipline hero, permissions banner, and rule cards', (
      tester,
    ) async {
      setMobileViewport(tester);
      final now = DateTime.now();
      when(() => appRulesRepo.getRules()).thenAnswer(
        (_) async => Success<List<MonitoredAppRule>, Failure>([
          MonitoredAppRule(
            packageName: 'com.instagram.android',
            appLabel: 'Instagram',
            usedTodayMinutes: 10,
            createdAt: now,
          ),
          MonitoredAppRule(
            packageName: 'com.zhiliaoapp.musically',
            appLabel: 'TikTok',
            usedTodayMinutes: 26,
            createdAt: now,
          ),
          MonitoredAppRule(
            packageName: 'com.twitter.android',
            appLabel: 'X',
            usedTodayMinutes: 35,
            lockedUntil: now.add(const Duration(days: 2, hours: 5)),
            createdAt: now,
          ),
        ]),
      );

      final appRulesBloc = createAppRulesBloc()..add(const AppRulesLoaded());
      final permissionsBloc = createPermissionsBloc()
        ..add(const PermissionsStatusRequested());

      await tester.pumpWidget(
        wrapPage(
          appRulesBloc: appRulesBloc,
          permissionsBloc: permissionsBloc,
          child: const HomeControlPage(cloudConnected: true),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      final ctx = tester.element(find.byType(HomeControlPage));
      expect(ctx.palette.canvas, AppColors.lightCanvas);
      expect(find.text('Perdón por pasarme'), findsOneWidget);
      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('TikTok'), findsOneWidget);
      expect(find.text('Configura los permisos'), findsOneWidget);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('X'), findsOneWidget);
      expect(find.text('Bloqueada'), findsOneWidget);
    });

    testWidgets('renders Obsidian Dark palette and empty state when no rules configured', (
      tester,
    ) async {
      setMobileViewport(tester);
      await tester.pumpWidget(
        wrapPage(
          themeMode: ThemeMode.dark,
          child: const HomeControlPage(cloudConnected: false),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      final ctx = tester.element(find.byType(HomeControlPage));
      expect(ctx.palette.canvas, AppColors.darkCanvas);
      expect(find.text('Aún no has bloqueado ninguna app'), findsOneWidget);
      expect(find.text('Elegir aplicaciones'), findsOneWidget);
    });
  });

  group('RuleEditorPage', () {
    testWidgets('shows default 30 min & 3 días sliders, picks app, adjusts sliders, and saves', (
      tester,
    ) async {
      setMobileViewport(tester);
      final appRulesBloc = createAppRulesBloc();

      await tester.pumpWidget(
        wrapPage(
          appRulesBloc: appRulesBloc,
          child: const RuleEditorPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Configurar regla'), findsOneWidget);
      expect(find.text('30 min'), findsOneWidget);
      expect(find.text('3 días'), findsOneWidget);
      expect(find.byType(Slider), findsNWidgets(2));

      // Tap app selector to open InstalledAppPickerSheet
      await tester.tap(find.text('Seleccionar aplicación'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('TikTok'), findsOneWidget);

      // Search filter and pick Instagram
      await tester.enterText(find.byType(TextField), 'insta');
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('TikTok'), findsNothing);
      await tester.tap(find.text('Instagram'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('com.instagram.android'), findsNothing);

      // Adjust sliders via BLoC-connected widgets
      final minutesSlider = tester.widget<Slider>(find.byType(Slider).first);
      minutesSlider.onChanged!(60);
      final daysSlider = tester.widget<Slider>(find.byType(Slider).last);
      daysSlider.onChanged!(5);
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('60 min'), findsOneWidget);
      expect(find.text('5 días'), findsOneWidget);

      // Save rule
      await tester.ensureVisible(find.text('Guardar regla'));
      await tester.tap(find.text('Guardar regla'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(appRulesBloc.state.rules.length, 1);
      expect(appRulesBloc.state.rules.first.dailyLimitMinutes, 60);
      expect(appRulesBloc.state.rules.first.punishmentDays, 5);
    });

    testWidgets('shows lockout protection notice when editing an actively locked rule', (
      tester,
    ) async {
      setMobileViewport(tester);
      final appRulesBloc = createAppRulesBloc()
        ..add(
          AppRulesDraftInitialized(
            rule: MonitoredAppRule(
              packageName: 'com.instagram.android',
              appLabel: 'Instagram',
              lockedUntil: DateTime.now().add(const Duration(days: 3)),
              createdAt: DateTime.now(),
            ),
          ),
        );

      await tester.pumpWidget(
        wrapPage(
          appRulesBloc: appRulesBloc,
          child: const RuleEditorPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Bloqueada'), findsOneWidget);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.text(
          'Esta app está castigada. No puedes modificar ni eliminar la regla hasta que termine el bloqueo.',
        ),
        findsOneWidget,
      );
      final sliders = tester.widgetList<Slider>(find.byType(Slider)).toList();
      expect(sliders.length, 2);
      expect(sliders[0].onChanged, isNull);
      expect(sliders[1].onChanged, isNull);
    });
  });

  group('LockoutApologyPage without hardware camera', () {
    testWidgets('falls back gracefully without camera, counts down 10s, and saves apology', (
      tester,
    ) async {
      setMobileViewport(tester);
      final recorderBloc = createRecorderBloc();
      final galleryBloc = createGalleryBloc();
      final trigger = LockoutTrigger(
        packageName: 'com.instagram.android',
        appLabel: 'Instagram',
        lockedUntil: DateTime.now().add(const Duration(days: 3)),
      );

      await tester.pumpWidget(
        wrapPage(
          themeMode: ThemeMode.dark,
          recorderBloc: recorderBloc,
          galleryBloc: galleryBloc,
          child: LockoutApologyPage(trigger: trigger),
        ),
      );

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(recorderBloc.state.phase, ApologyRecorderPhase.recording);
      expect(recorderBloc.state.cameraUnavailable, isTrue);
      expect(
        find.text(
          'Cámara no disponible en este dispositivo; grabando registro de recaída.',
        ),
        findsOneWidget,
      );
      expect(find.text('REC'), findsOneWidget);

      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(recorderBloc.state.phase, ApologyRecorderPhase.completed);
      expect(find.text('GUARDADO'), findsOneWidget);
      expect(find.text('Volver a Perdón por pasarme'), findsOneWidget);
      verify(() => apologyRepo.saveRecord(any())).called(1);
    });
  });

  group('ApologyGalleryPage', () {
    testWidgets('renders empty state, then grid with records and player fallback sheet', (
      tester,
    ) async {
      setMobileViewport(tester);
      final galleryBloc = createGalleryBloc();

      await tester.pumpWidget(
        wrapPage(
          galleryBloc: galleryBloc,
          child: const ApologyGalleryPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Mis disculpas'), findsOneWidget);
      expect(find.text('Cero recaídas registradas'), findsOneWidget);

      when(() => apologyRepo.getRecords()).thenAnswer(
        (_) async => Success<List<ApologyVideoRecord>, Failure>([
          ApologyVideoRecord(
            id: 'rec-1',
            packageName: 'com.instagram.android',
            appLabel: 'Instagram',
            localFilePath: '/nonexistent/apology_1.mp4',
            daysRemainingAtAttempt: 3,
            createdAt: DateTime(2026, 6, 15, 18, 30),
          ),
        ]),
      );

      galleryBloc.add(const ApologyGalleryLoaded());
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('Sincronizar pendientes'), findsOneWidget);
      expect(find.text('Local'), findsNothing);
      expect(find.text('Cloud'), findsNothing);
      expect(find.text('Privado'), findsOneWidget);

      await tester.tap(find.text('Instagram'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text('El archivo de vídeo ya no está en este dispositivo.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cerrar'));
      await tester.pump(const Duration(milliseconds: 400));
    });
  });

  group('PreferencesSheet, PermissionsSheet & FloatingGlassDock', () {
    testWidgets('PreferencesSheet switches Sistema / Claro / Oscuro and updates ThemeCubit', (
      tester,
    ) async {
      setMobileViewport(tester);
      final themeCubit = ThemeCubit(prefs);
      final permissionsBloc = createPermissionsBloc();

      await tester.pumpWidget(
        wrapPage(
          themeCubit: themeCubit,
          permissionsBloc: permissionsBloc,
          child: const PreferencesSheet(cloudConnected: true),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Apariencia y sistema'), findsOneWidget);
      expect(find.text('Sistema'), findsOneWidget);
      expect(find.text('Claro'), findsOneWidget);
      expect(find.text('Oscuro'), findsOneWidget);
      expect(find.text('Permisos de la aplicación'), findsOneWidget);
      expect(find.text('Conectado a Firebase'), findsNothing);

      await tester.tap(find.text('Claro'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(themeCubit.state, ThemeMode.light);

      await tester.tap(find.text('Oscuro'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(themeCubit.state, ThemeMode.dark);

      await tester.tap(find.text('Sistema'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(themeCubit.state, ThemeMode.system);
    });

    testWidgets('PermissionsSheet displays 5 steps and triggers permission requests', (
      tester,
    ) async {
      setMobileViewport(tester);
      final permissionsBloc = createPermissionsBloc()
        ..add(const PermissionsStatusRequested());

      await tester.pumpWidget(
        wrapPage(
          permissionsBloc: permissionsBloc,
          child: const PermissionsSheet(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Permisos necesarios'), findsOneWidget);
      expect(find.text('Acceso al tiempo de uso'), findsOneWidget);
      expect(find.text('Activar'), findsWidgets);

      await tester.tap(find.text('Activar').first);
      await tester.pump(const Duration(milliseconds: 200));
      verify(
        () => permissionsRepo.openPermissionSettings(
          AndroidPermissionType.usageStats,
        ),
      ).called(1);
    });

    testWidgets('FloatingGlassDock renders 3 destinations and reports selection', (
      tester,
    ) async {
      setMobileViewport(tester);
      var selectedIndex = 0;

      await tester.pumpWidget(
        wrapPage(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: FloatingGlassDock(
              currentIndex: selectedIndex,
              onDestinationSelected: (index) => selectedIndex = index,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Control'), findsOneWidget);
      expect(find.text('Reglas'), findsOneWidget);
      expect(find.text('Disculpas'), findsOneWidget);

      await tester.tap(find.text('Reglas'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(selectedIndex, 1);

      await tester.tap(find.text('Disculpas'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(selectedIndex, 2);
    });
  });
}
