import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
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

final class _MockAppRulesRepository extends Mock implements AppRulesRepository {}

void main() {
  late _MockAppRulesRepository repository;
  late StreamController<LockoutTrigger> lockoutController;
  final fixedNow = DateTime(2026, 6, 15, 12);

  MonitoredAppRule buildRule({
    String packageName = 'com.instagram.android',
    String appLabel = 'Instagram',
    int dailyLimitMinutes = 30,
    int punishmentDays = 3,
    int usedTodayMinutes = 10,
    DateTime? lockedUntil,
  }) {
    return MonitoredAppRule(
      packageName: packageName,
      appLabel: appLabel,
      dailyLimitMinutes: dailyLimitMinutes,
      punishmentDays: punishmentDays,
      usedTodayMinutes: usedTodayMinutes,
      lockedUntil: lockedUntil,
      createdAt: fixedNow,
    );
  }

  setUpAll(() {
    registerFallbackValue(buildRule());
  });

  setUp(() {
    repository = _MockAppRulesRepository();
    lockoutController = StreamController<LockoutTrigger>.broadcast();
    when(() => repository.watchLockoutTriggers()).thenAnswer(
      (_) => lockoutController.stream,
    );
  });

  tearDown(() async {
    await lockoutController.close();
  });

  AppRulesBloc buildBloc() {
    return AppRulesBloc(
      getMonitoredRules: GetMonitoredRulesUseCase(repository),
      saveAppRule: SaveAppRuleUseCase(repository),
      deleteAppRule: DeleteAppRuleUseCase(repository, now: () => fixedNow),
      getInstalledApps: GetInstalledAppsUseCase(repository),
      syncUsageAndLockouts: SyncUsageAndLockoutsUseCase(repository),
      triggerManualLockout: TriggerManualLockoutUseCase(repository),
      repository: repository,
    );
  }

  group('AppRulesBloc', () {
    blocTest<AppRulesBloc, AppRulesState>(
      'emits [loading, loaded] on AppRulesLoaded',
      build: () {
        when(() => repository.getRules()).thenAnswer(
          (_) async => Success<List<MonitoredAppRule>, Failure>([buildRule()]),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AppRulesLoaded()),
      expect: () => <AppRulesState>[
        const AppRulesState(status: AppRulesStatus.loading),
        AppRulesState(status: AppRulesStatus.loaded, rules: [buildRule()]),
      ],
    );

    blocTest<AppRulesBloc, AppRulesState>(
      'emits [loading, failure] when AppRulesLoaded fails',
      build: () {
        when(() => repository.getRules()).thenAnswer(
          (_) async => const Err<List<MonitoredAppRule>, Failure>(
            CacheFailure('Corrupt cache'),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AppRulesLoaded()),
      expect: () => const <AppRulesState>[
        AppRulesState(status: AppRulesStatus.loading),
        AppRulesState(
          status: AppRulesStatus.failure,
          errorMessage: 'Corrupt cache',
        ),
      ],
    );

    blocTest<AppRulesBloc, AppRulesState>(
      'updates draft sliders (30m -> 45m, 3d -> 7d) and saves rule cleanly',
      build: () {
        when(() => repository.saveRule(any())).thenAnswer((invocation) async {
          final arg = invocation.positionalArguments.first as MonitoredAppRule;
          return Success<MonitoredAppRule, Failure>(arg);
        });
        return buildBloc();
      },
      act: (bloc) {
        bloc
          ..add(
            const AppRulesDraftAppSelected(
              InstalledApp(
                packageName: 'com.instagram.android',
                appLabel: 'Instagram',
              ),
            ),
          )
          ..add(const AppRulesDraftLimitChanged(45))
          ..add(const AppRulesDraftPunishmentDaysChanged(7))
          ..add(const AppRulesSaved());
      },
      expect: () => <Matcher>[
        isA<AppRulesState>()
            .having((s) => s.draftPackageName, 'pkg', 'com.instagram.android')
            .having((s) => s.draftDailyLimitMinutes, 'limit', 30)
            .having((s) => s.draftPunishmentDays, 'days', 3),
        isA<AppRulesState>().having((s) => s.draftDailyLimitMinutes, 'limit', 45),
        isA<AppRulesState>().having((s) => s.draftPunishmentDays, 'days', 7),
        isA<AppRulesState>().having((s) => s.status, 'status', AppRulesStatus.saving),
        isA<AppRulesState>()
            .having((s) => s.status, 'status', AppRulesStatus.loaded)
            .having((s) => s.feedbackType, 'feedback', AppRulesFeedbackType.saved)
            .having((s) => s.editingExistingRule, 'editing', isTrue)
            .having((s) => s.rules.length, 'rules length', 1),
      ],
    );

    blocTest<AppRulesBloc, AppRulesState>(
      'deletes unlocked rule and emits deleted feedback',
      build: () {
        when(() => repository.getRules()).thenAnswer(
          (_) async => Success<List<MonitoredAppRule>, Failure>([
            buildRule(usedTodayMinutes: 0),
          ]),
        );
        when(() => repository.deleteRule('com.instagram.android')).thenAnswer(
          (_) async => const Success<void, Failure>(null),
        );
        return buildBloc();
      },
      seed: () => AppRulesState(
        status: AppRulesStatus.loaded,
        rules: [buildRule(usedTodayMinutes: 0)],
        draftPackageName: 'com.instagram.android',
        draftAppLabel: 'Instagram',
        editingExistingRule: true,
      ),
      act: (bloc) => bloc.add(const AppRulesDeleted('com.instagram.android')),
      expect: () => <Matcher>[
        isA<AppRulesState>().having((s) => s.status, 'status', AppRulesStatus.saving),
        isA<AppRulesState>()
            .having((s) => s.rules, 'rules', isEmpty)
            .having((s) => s.feedbackType, 'feedback', AppRulesFeedbackType.deleted)
            .having((s) => s.editingExistingRule, 'editing', isFalse),
      ],
    );

    blocTest<AppRulesBloc, AppRulesState>(
      'emits lockoutProtected feedback when attempting to delete an active locked rule',
      build: () {
        final locked = buildRule(
          lockedUntil: fixedNow.add(const Duration(days: 2)),
        );
        when(() => repository.getRules()).thenAnswer(
          (_) async => Success<List<MonitoredAppRule>, Failure>([locked]),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AppRulesDeleted('com.instagram.android')),
      expect: () => <Matcher>[
        isA<AppRulesState>().having((s) => s.status, 'status', AppRulesStatus.saving),
        isA<AppRulesState>().having(
          (s) => s.feedbackType,
          'feedback',
          AppRulesFeedbackType.lockoutProtected,
        ),
      ],
    );

    blocTest<AppRulesBloc, AppRulesState>(
      'triggers manual lockout and populates pendingLockoutTrigger, then clears it on handled',
      build: () {
        final locked = buildRule(
          lockedUntil: fixedNow.add(const Duration(days: 3)),
        );
        when(() => repository.activateLockout('com.instagram.android')).thenAnswer(
          (_) async => Success<MonitoredAppRule, Failure>(locked),
        );
        return buildBloc();
      },
      act: (bloc) {
        bloc
          ..add(const AppRulesManualLockoutTriggered('com.instagram.android'))
          ..add(const AppRulesLockoutHandled());
      },
      expect: () => <Matcher>[
        isA<AppRulesState>()
            .having(
              (s) => s.pendingLockoutTrigger?.packageName,
              'trigger pkg',
              'com.instagram.android',
            )
            .having((s) => s.rules.length, 'rules length', 1),
        isA<AppRulesState>().having(
          (s) => s.pendingLockoutTrigger,
          'trigger cleared',
          isNull,
        ),
      ],
    );

    blocTest<AppRulesBloc, AppRulesState>(
      'reacts to native lockout stream, pending lockout check, installed apps, sync, and feedback clear',
      build: () {
        final pending = LockoutTrigger(
          packageName: 'com.zhiliaoapp.musically',
          appLabel: 'TikTok',
          lockedUntil: fixedNow.add(const Duration(days: 2)),
        );
        when(() => repository.consumePendingLockout()).thenAnswer(
          (_) async => Success<LockoutTrigger?, Failure>(pending),
        );
        when(() => repository.getInstalledApps()).thenAnswer(
          (_) async => const Success<List<InstalledApp>, Failure>([
            InstalledApp(
              packageName: 'com.zhiliaoapp.musically',
              appLabel: 'TikTok',
            ),
          ]),
        );
        when(() => repository.syncUsageAndEvaluateLockouts()).thenAnswer(
          (_) async => Success<List<MonitoredAppRule>, Failure>([
            buildRule(usedTodayMinutes: 25),
          ]),
        );
        return buildBloc();
      },
      act: (bloc) async {
        bloc
          ..add(const AppRulesPendingLockoutChecked())
          ..add(const AppRulesInstalledAppsRequested())
          ..add(const AppRulesSynced())
          ..add(AppRulesDraftInitialized(rule: buildRule()))
          ..add(const AppRulesFeedbackCleared());
        lockoutController.add(
          LockoutTrigger(
            packageName: 'com.instagram.android',
            appLabel: 'Instagram',
            lockedUntil: fixedNow.add(const Duration(days: 3)),
          ),
        );
      },
      verify: (bloc) {
        expect(bloc.state.installedApps.length, 1);
        expect(bloc.state.rules.first.usedTodayMinutes, 25);
        expect(bloc.state.editingExistingRule, isTrue);
        expect(
          bloc.state.pendingLockoutTrigger?.packageName,
          'com.instagram.android',
        );
      },
    );
  });
}
