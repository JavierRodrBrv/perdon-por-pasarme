import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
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

final class _MockAppRulesRepository extends Mock implements AppRulesRepository {}

void main() {
  late _MockAppRulesRepository repository;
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
  });

  group('MonitoredAppRule entity helpers', () {
    test('calculates usageProgress, statusAt, lockout remaining, and copyWith', () {
      final onTrack = buildRule(usedTodayMinutes: 15);
      expect(onTrack.usageProgress, 0.5);
      expect(onTrack.isLockedAt(fixedNow), isFalse);
      expect(onTrack.remainingLockoutAt(fixedNow), Duration.zero);
      expect(onTrack.remainingDaysCeilAt(fixedNow), 0);
      expect(onTrack.statusAt(fixedNow), AppRuleStatus.onTrack);

      final warning = onTrack.copyWith(usedTodayMinutes: 25);
      expect(warning.usageProgress, closeTo(25 / 30, 0.0001));
      expect(warning.statusAt(fixedNow), AppRuleStatus.warning);

      final zeroUsage = buildRule(usedTodayMinutes: -5);
      expect(zeroUsage.usageProgress, 0.0);

      final zeroLimit = buildRule(dailyLimitMinutes: 0, usedTodayMinutes: 5);
      expect(zeroLimit.usageProgress, 1.0);

      final overLimit = buildRule(usedTodayMinutes: 60);
      expect(overLimit.usageProgress, 1.0);

      final lockedUntil = fixedNow.add(const Duration(days: 2, hours: 3));
      final locked = onTrack.copyWith(lockedUntil: lockedUntil);
      expect(locked.isLockedAt(fixedNow), isTrue);
      expect(locked.statusAt(fixedNow), AppRuleStatus.locked);
      expect(locked.remainingLockoutAt(fixedNow), const Duration(days: 2, hours: 3));
      expect(locked.remainingDaysCeilAt(fixedNow), 3);

      final unlocked = locked.copyWith(clearLockedUntil: true);
      expect(unlocked.lockedUntil, isNull);
      expect(unlocked.isLockedAt(fixedNow), isFalse);
    });
  });

  group('LockoutTrigger & InstalledApp entities', () {
    test('LockoutTrigger calculates remaining duration and ceil days', () {
      final active = LockoutTrigger(
        packageName: 'com.zhiliaoapp.musically',
        appLabel: 'TikTok',
        lockedUntil: fixedNow.add(const Duration(hours: 25)),
      );
      expect(active.remainingAt(fixedNow), const Duration(hours: 25));
      expect(active.remainingDaysCeilAt(fixedNow), 2);
      expect(active.props, [
        'com.zhiliaoapp.musically',
        'TikTok',
        fixedNow.add(const Duration(hours: 25)),
        false,
      ]);

      final expired = LockoutTrigger(
        packageName: 'com.zhiliaoapp.musically',
        appLabel: 'TikTok',
        lockedUntil: fixedNow.subtract(const Duration(minutes: 1)),
      );
      expect(expired.remainingAt(fixedNow), Duration.zero);
      expect(expired.remainingDaysCeilAt(fixedNow), 0);
    });

    test('InstalledApp supports value equality', () {
      const appA = InstalledApp(
        packageName: 'com.instagram.android',
        appLabel: 'Instagram',
      );
      const appB = InstalledApp(
        packageName: 'com.instagram.android',
        appLabel: 'Instagram',
      );
      expect(appA, appB);
      expect(appA.isSystemApp, isFalse);
    });
  });

  group('SaveAppRuleUseCase', () {
    test('rejects invalid package/label, daily limit < 1, and punishment < 1', () async {
      final useCase = SaveAppRuleUseCase(repository);

      final emptyPkg = await useCase(buildRule(packageName: '   '));
      expect(emptyPkg.failureOrNull, isA<ValidationFailure>());

      final emptyLabel = await useCase(buildRule(appLabel: ''));
      expect(emptyLabel.failureOrNull, isA<ValidationFailure>());

      final invalidLimit = await useCase(buildRule(dailyLimitMinutes: 0));
      expect(invalidLimit.failureOrNull, isA<ValidationFailure>());

      final invalidPunishment = await useCase(buildRule(punishmentDays: 0));
      expect(invalidPunishment.failureOrNull, isA<ValidationFailure>());

      verifyNever(() => repository.saveRule(any()));
    });

    test('delegates valid rule to repository', () async {
      final rule = buildRule();
      when(() => repository.saveRule(rule)).thenAnswer(
        (_) async => Success<MonitoredAppRule, Failure>(rule),
      );
      final useCase = SaveAppRuleUseCase(repository);

      final result = await useCase(rule);

      expect(result, Success<MonitoredAppRule, Failure>(rule));
      verify(() => repository.saveRule(rule)).called(1);
    });
  });

  group('DeleteAppRuleUseCase', () {
    test('returns ValidationFailure when packageName is empty', () async {
      final useCase = DeleteAppRuleUseCase(repository, now: () => fixedNow);

      final result = await useCase('   ');

      expect(result.failureOrNull, isA<ValidationFailure>());
      verifyNever(() => repository.getRules());
      verifyNever(() => repository.deleteRule(any()));
    });

    test('blocks deletion with LockoutActiveFailure when rule has active lockout', () async {
      final lockedRule = buildRule(
        lockedUntil: fixedNow.add(const Duration(days: 2)),
      );
      when(() => repository.getRules()).thenAnswer(
        (_) async => Success<List<MonitoredAppRule>, Failure>([lockedRule]),
      );
      final useCase = DeleteAppRuleUseCase(repository, now: () => fixedNow);

      final result = await useCase(lockedRule.packageName);

      expect(result.failureOrNull, isA<LockoutActiveFailure>());
      verifyNever(() => repository.deleteRule(any()));
    });

    test('deletes rule when lockout is expired or absent', () async {
      final expiredRule = buildRule(
        usedTodayMinutes: 0,
        lockedUntil: fixedNow.subtract(const Duration(seconds: 5)),
      );
      when(() => repository.getRules()).thenAnswer(
        (_) async => Success<List<MonitoredAppRule>, Failure>([expiredRule]),
      );
      when(() => repository.deleteRule(expiredRule.packageName)).thenAnswer(
        (_) async => const Success<void, Failure>(null),
      );
      final useCase = DeleteAppRuleUseCase(repository, now: () => fixedNow);

      final result = await useCase('  ${expiredRule.packageName}  ');

      expect(result.isSuccess, isTrue);
      verify(() => repository.deleteRule(expiredRule.packageName)).called(1);
    });

    test('blocks deletion when app already has daily usage today (> 0 min)', () async {
      final usedRule = buildRule(usedTodayMinutes: 1);
      when(() => repository.getRules()).thenAnswer(
        (_) async => Success<List<MonitoredAppRule>, Failure>([usedRule]),
      );
      final useCase = DeleteAppRuleUseCase(repository, now: () => fixedNow);

      final result = await useCase(usedRule.packageName);

      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<LockoutActiveFailure>());
      verifyNever(() => repository.deleteRule(any()));
    });

    test('propagates failure when repository.getRules fails', () async {
      const failure = CacheFailure('Cannot read');
      when(() => repository.getRules()).thenAnswer(
        (_) async => const Err<List<MonitoredAppRule>, Failure>(failure),
      );
      final useCase = DeleteAppRuleUseCase(repository, now: () => fixedNow);

      final result = await useCase('com.instagram.android');

      expect(result, const Err<void, Failure>(failure));
      verifyNever(() => repository.deleteRule(any()));
    });
  });

  group('Other AppRules UseCases', () {
    test('GetMonitoredRulesUseCase delegates to repository.getRules', () async {
      final rules = [buildRule()];
      when(() => repository.getRules()).thenAnswer(
        (_) async => Success<List<MonitoredAppRule>, Failure>(rules),
      );

      final result = await GetMonitoredRulesUseCase(repository)(const NoParams());

      expect(result, Success<List<MonitoredAppRule>, Failure>(rules));
    });

    test('GetInstalledAppsUseCase delegates to repository.getInstalledApps', () async {
      const apps = [
        InstalledApp(packageName: 'com.instagram.android', appLabel: 'Instagram'),
      ];
      when(() => repository.getInstalledApps()).thenAnswer(
        (_) async => const Success<List<InstalledApp>, Failure>(apps),
      );

      final result = await GetInstalledAppsUseCase(repository)(const NoParams());

      expect(result, const Success<List<InstalledApp>, Failure>(apps));
    });

    test('SyncUsageAndLockoutsUseCase delegates to repository.syncUsageAndEvaluateLockouts', () async {
      final rules = [buildRule(usedTodayMinutes: 35)];
      when(() => repository.syncUsageAndEvaluateLockouts()).thenAnswer(
        (_) async => Success<List<MonitoredAppRule>, Failure>(rules),
      );

      final result = await SyncUsageAndLockoutsUseCase(repository)(
        const NoParams(),
      );

      expect(result, Success<List<MonitoredAppRule>, Failure>(rules));
    });

    test('TriggerManualLockoutUseCase validates package name and delegates', () async {
      final useCase = TriggerManualLockoutUseCase(repository);

      final invalid = await useCase(' ');
      expect(invalid.failureOrNull, isA<ValidationFailure>());
      verifyNever(() => repository.activateLockout(any()));

      final locked = buildRule(
        lockedUntil: fixedNow.add(const Duration(days: 3)),
      );
      when(() => repository.activateLockout('com.instagram.android')).thenAnswer(
        (_) async => Success<MonitoredAppRule, Failure>(locked),
      );

      final valid = await useCase(' com.instagram.android ');
      expect(valid, Success<MonitoredAppRule, Failure>(locked));
      verify(() => repository.activateLockout('com.instagram.android')).called(1);
    });
  });
}
