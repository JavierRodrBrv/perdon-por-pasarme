import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:perdon_por_pasarme/core/error/exceptions.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/datasources/app_rules_firebase_data_source.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/datasources/app_rules_local_data_source.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/models/installed_app_model.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/models/monitored_app_rule_model.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/repositories/app_rules_repository_impl.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/installed_app.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/lockout_trigger.dart';
import 'package:perdon_por_pasarme/features/permissions/data/datasources/android_platform_bridge_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _MockAppRulesFirebaseDataSource extends Mock
    implements AppRulesFirebaseDataSource {}

final class _MockAndroidPlatformBridge extends Mock
    implements AndroidPlatformBridgeDataSource {}

final class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

final class _MockUser extends Mock implements User {}

final class _MockUserCredential extends Mock implements UserCredential {}

// ignore: subtype_of_sealed_class
final class _MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

// ignore: subtype_of_sealed_class
final class _MockCollectionReference extends Mock
    implements CollectionReference<Map<String, Object?>> {}

// ignore: subtype_of_sealed_class
final class _MockDocumentReference extends Mock
    implements DocumentReference<Map<String, Object?>> {}

// ignore: subtype_of_sealed_class
final class _MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, Object?>> {}

// ignore: subtype_of_sealed_class
final class _MockQueryDocumentSnapshot extends Mock
    implements QueryDocumentSnapshot<Map<String, Object?>> {}

void main() {
  final fixedNow = DateTime(2026, 6, 15, 12);

  MonitoredAppRuleModel buildModel({
    String packageName = 'com.instagram.android',
    String appLabel = 'Instagram',
    int dailyLimitMinutes = 30,
    int punishmentDays = 3,
    int usedTodayMinutes = 5,
    DateTime? lockedUntil,
  }) {
    return MonitoredAppRuleModel(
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
    registerFallbackValue(buildModel());
    registerFallbackValue(<MonitoredAppRuleModel>[]);
  });

  group('InstalledAppModel', () {
    test('maps entity, platform map, and throws FormatException when packageName missing', () {
      const entity = InstalledApp(
        packageName: 'com.zhiliaoapp.musically',
        appLabel: 'TikTok',
      );
      final fromEntity = InstalledAppModel.fromEntity(entity);
      expect(fromEntity.toEntity(), entity);

      final parsed = InstalledAppModel.fromPlatformMap(<Object?, Object?>{
        'packageName': ' com.twitter.android ',
        'appLabel': ' ',
        'isSystemApp': true,
      });
      expect(parsed.packageName, 'com.twitter.android');
      expect(parsed.appLabel, 'com.twitter.android');
      expect(parsed.isSystemApp, isTrue);

      expect(
        () => InstalledAppModel.fromPlatformMap(<Object?, Object?>{}),
        throwsFormatException,
      );
    });
  });

  group('MonitoredAppRuleModel', () {
    test('round-trips JSON, native map, and Firestore map with truncation/clamping', () {
      final lockedUntil = fixedNow.add(const Duration(days: 3));
      final model = buildModel(lockedUntil: lockedUntil);

      final json = model.toJson();
      final decoded = MonitoredAppRuleModel.fromJson(json);
      expect(decoded.toEntity(), model.toEntity());

      final nativeMap = model.toNativeMap();
      expect(nativeMap['packageName'], 'com.instagram.android');
      expect(nativeMap['dailyLimitMinutes'], 30);
      expect(nativeMap['punishmentDays'], 3);
      expect(
        nativeMap['lockedUntilEpochMs'],
        lockedUntil.millisecondsSinceEpoch,
      );

      final firestoreMap = model.toFirestoreMap();
      expect(firestoreMap['packageName'], 'com.instagram.android');
      expect(firestoreMap['lockedUntil'], isA<Timestamp>());
      expect(firestoreMap['updatedAt'], isA<FieldValue>());

      final fromFirestore = MonitoredAppRuleModel.fromFirestoreMap(
        'com.instagram.android',
        <String, Object?>{
          'appLabel': 'Instagram',
          'dailyLimitMinutes': 45,
          'punishmentDays': 5,
          'usedTodayMinutes': 12,
          'lockedUntil': Timestamp.fromDate(lockedUntil),
          'updatedAt': Timestamp.fromDate(fixedNow),
        },
      );
      expect(fromFirestore.packageName, 'com.instagram.android');
      expect(fromFirestore.dailyLimitMinutes, 45);
      expect(fromFirestore.punishmentDays, 5);
      expect(fromFirestore.usedTodayMinutes, 12);
      expect(fromFirestore.lockedUntil, lockedUntil);
      expect(fromFirestore.createdAt, fixedNow);
    });

    test('handles fallback defaults, truncation, copyWith, and missing package errors', () {
      final longPkg = 'a' * 200;
      final longLabel = 'b' * 120;
      final extreme = MonitoredAppRuleModel(
        packageName: longPkg,
        appLabel: longLabel,
        dailyLimitMinutes: 5000,
        punishmentDays: 999,
        usedTodayMinutes: -5,
        createdAt: fixedNow,
      );
      final fsMap = extreme.toFirestoreMap();
      expect((fsMap['packageName']! as String).length, 160);
      expect((fsMap['appLabel']! as String).length, 80);
      expect(fsMap['dailyLimitMinutes'], 1440);
      expect(fsMap['punishmentDays'], 365);
      expect(fsMap['usedTodayMinutes'], 0);

      final parsedDefaults = MonitoredAppRuleModel.fromJson(<String, Object?>{
        'packageName': 'com.app',
        'dailyLimitMinutes': -10,
        'punishmentDays': 0,
        'usedTodayMinutes': -2,
      });
      expect(parsedDefaults.appLabel, 'com.app');
      expect(parsedDefaults.dailyLimitMinutes, 1);
      expect(parsedDefaults.punishmentDays, 1);
      expect(parsedDefaults.usedTodayMinutes, 0);

      final cleared = buildModel(
        lockedUntil: fixedNow.add(const Duration(days: 1)),
      ).copyWith(clearLockedUntil: true);
      expect(cleared.lockedUntil, isNull);

      expect(
        () => MonitoredAppRuleModel.fromJson(<String, Object?>{}),
        throwsFormatException,
      );
      expect(
        () => MonitoredAppRuleModel.fromFirestoreMap('', <String, Object?>{}),
        throwsFormatException,
      );
    });
  });

  group('AppRulesLocalDataSourceImpl', () {
    test('returns empty list initially, upserts, updates, and deletes rules', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final dataSource = AppRulesLocalDataSourceImpl(prefs);

      expect(await dataSource.getRules(), isEmpty);

      final rule1 = buildModel();
      await dataSource.upsertRule(rule1);
      expect((await dataSource.getRules()).length, 1);

      final updated = rule1.copyWith(dailyLimitMinutes: 45);
      await dataSource.upsertRule(updated);
      final afterUpdate = await dataSource.getRules();
      expect(afterUpdate.length, 1);
      expect(afterUpdate.first.dailyLimitMinutes, 45);

      await dataSource.deleteRule(rule1.packageName);
      expect(await dataSource.getRules(), isEmpty);
    });

    test('throws CacheException on invalid JSON or non-list payload', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppRulesLocalDataSourceImpl.storageKey: '{"not": "a list"}',
      });
      final prefs = await SharedPreferences.getInstance();
      final dataSource = AppRulesLocalDataSourceImpl(prefs);

      await expectLater(dataSource.getRules(), throwsA(isA<CacheException>()));

      await prefs.setString(AppRulesLocalDataSourceImpl.storageKey, '{bad');
      await expectLater(dataSource.getRules(), throwsA(isA<CacheException>()));
    });
  });

  group('AppRulesFirebaseDataSourceImpl', () {
    test('no-ops cleanly when cloud is disabled', () async {
      final dataSource = AppRulesFirebaseDataSourceImpl();
      expect(dataSource.isAvailable, isFalse);
      expect(await dataSource.fetchRules(), isEmpty);
      await dataSource.upsertRule(buildModel());
      await dataSource.deleteRule('com.instagram.android');
    });

    test('fetches, upserts, deletes rules with anonymous auth and maps Firebase errors', () async {
      final auth = _MockFirebaseAuth();
      final firestore = _MockFirebaseFirestore();
      final usersCol = _MockCollectionReference();
      final userDoc = _MockDocumentReference();
      final rulesCol = _MockCollectionReference();
      final ruleDoc = _MockDocumentReference();
      final snapshot = _MockQuerySnapshot();
      final validDoc = _MockQueryDocumentSnapshot();
      final invalidDoc = _MockQueryDocumentSnapshot();
      final user = _MockUser();
      final credential = _MockUserCredential();

      when(() => user.uid).thenReturn('uid-123');
      when(() => credential.user).thenReturn(user);
      when(() => auth.currentUser).thenReturn(null);
      when(() => auth.signInAnonymously()).thenAnswer((_) async => credential);

      when(() => firestore.collection('users')).thenReturn(usersCol);
      when(() => usersCol.doc('uid-123')).thenReturn(userDoc);
      when(() => userDoc.collection('app_rules')).thenReturn(rulesCol);
      when(() => rulesCol.doc(any())).thenReturn(ruleDoc);
      when(() => rulesCol.get()).thenAnswer((_) async => snapshot);
      when(() => snapshot.docs).thenReturn([validDoc, invalidDoc]);

      when(() => validDoc.id).thenReturn('com.instagram.android');
      when(() => validDoc.data()).thenReturn(<String, Object?>{
        'appLabel': 'Instagram',
        'dailyLimitMinutes': 30,
        'punishmentDays': 3,
      });
      when(() => invalidDoc.id).thenReturn('');
      when(() => invalidDoc.data()).thenReturn(<String, Object?>{});

      when(() => ruleDoc.set(any())).thenAnswer((_) async {});
      when(() => ruleDoc.delete()).thenAnswer((_) async {});

      final ds = AppRulesFirebaseDataSourceImpl(
        auth: auth,
        firestore: firestore,
        isCloudAvailable: true,
      );
      expect(ds.isAvailable, isTrue);

      final fetched = await ds.fetchRules();
      expect(fetched.length, 1);
      expect(fetched.first.packageName, 'com.instagram.android');

      when(() => auth.currentUser).thenReturn(user);
      await ds.upsertRule(buildModel());
      verify(() => ruleDoc.set(any())).called(1);

      await ds.deleteRule('   ');
      verifyNever(() => ruleDoc.delete());

      await ds.deleteRule('com.instagram.android');
      verify(() => ruleDoc.delete()).called(1);

      when(() => rulesCol.get()).thenThrow(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );
      await expectLater(ds.fetchRules(), throwsA(isA<ServerException>()));

      when(() => ruleDoc.set(any())).thenThrow(
        FirebaseAuthException(code: 'operation-not-allowed'),
      );
      await expectLater(
        ds.upsertRule(buildModel()),
        throwsA(isA<AuthException>()),
      );

      when(() => ruleDoc.delete()).thenThrow(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );
      await expectLater(
        ds.deleteRule('com.instagram.android'),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('AppRulesRepositoryImpl', () {
    late AppRulesLocalDataSourceImpl localDataSource;
    late _MockAppRulesFirebaseDataSource firebaseDataSource;
    late _MockAndroidPlatformBridge platformBridge;
    late AppRulesRepositoryImpl repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      localDataSource = AppRulesLocalDataSourceImpl(prefs);
      firebaseDataSource = _MockAppRulesFirebaseDataSource();
      platformBridge = _MockAndroidPlatformBridge();

      when(() => firebaseDataSource.isAvailable).thenReturn(false);
      when(() => platformBridge.syncRulesToNative(any())).thenAnswer(
        (_) async => true,
      );
      when(() => platformBridge.getNativeLockedRules()).thenAnswer(
        (_) async => const <String, DateTime>{},
      );

      repository = AppRulesRepositoryImpl(
        localDataSource: localDataSource,
        firebaseDataSource: firebaseDataSource,
        platformBridge: platformBridge,
        now: () => fixedNow,
      );
    });

    test('getRules hydrates from Firestore when local cache is empty and cloud available', () async {
      final cloudRule = buildModel();
      when(() => firebaseDataSource.isAvailable).thenReturn(true);
      when(() => firebaseDataSource.fetchRules()).thenAnswer(
        (_) async => [cloudRule],
      );

      final result = await repository.getRules();

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, [cloudRule.toEntity()]);
      expect((await localDataSource.getRules()).length, 1);
      verify(() => platformBridge.syncRulesToNative(any())).called(1);
    });

    test('saveRule persists locally, syncs native, and tolerates cloud failure offline-first', () async {
      when(() => firebaseDataSource.isAvailable).thenReturn(true);
      when(() => firebaseDataSource.upsertRule(any())).thenThrow(
        const ServerException('Offline'),
      );

      final rule = buildModel().toEntity();
      final result = await repository.saveRule(rule);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, rule);
      expect((await localDataSource.getRules()).length, 1);
      verify(() => platformBridge.syncRulesToNative(any())).called(1);
    });

    test('saveRule ignores MISSING_PLUGIN from native bridge', () async {
      when(() => platformBridge.syncRulesToNative(any())).thenThrow(
        const PlatformBridgeException(
          'Missing',
          code: AndroidPlatformBridgeDataSourceImpl.missingPluginCode,
        ),
      );

      final result = await repository.saveRule(buildModel().toEntity());
      expect(result.isSuccess, isTrue);
    });

    test('saveRule rejects overwriting an actively locked rule with LockoutActiveFailure', () async {
      final lockedRule = buildModel(
        packageName: 'com.miui.compass',
        appLabel: 'Brújula',
        lockedUntil: fixedNow.add(const Duration(days: 3)),
      );
      await localDataSource.upsertRule(lockedRule);

      final attempt = buildModel(
        packageName: 'com.miui.compass',
        appLabel: 'Brújula',
      ).toEntity();
      final result = await repository.saveRule(attempt);

      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<LockoutActiveFailure>());
      final persisted = await localDataSource.getRules();
      expect(persisted.first.lockedUntil, fixedNow.add(const Duration(days: 3)));
    });

    test('deleteRule deletes locally, syncs native, and attempts cloud delete', () async {
      await localDataSource.upsertRule(buildModel());
      when(() => firebaseDataSource.isAvailable).thenReturn(true);
      when(() => firebaseDataSource.deleteRule(any())).thenAnswer((_) async {});

      final result = await repository.deleteRule('com.instagram.android');

      expect(result.isSuccess, isTrue);
      expect(await localDataSource.getRules(), isEmpty);
      verify(() => platformBridge.syncRulesToNative(const [])).called(1);
      verify(
        () => firebaseDataSource.deleteRule('com.instagram.android'),
      ).called(1);
    });

    test('syncUsageAndEvaluateLockouts evaluates expired lockouts, native locks, and limit breaches', () async {
      final ruleA = buildModel(
        packageName: 'com.app.breach',
        appLabel: 'BreachApp',
      );
      final ruleB = buildModel(
        packageName: 'com.app.expired',
        appLabel: 'ExpiredApp',
        usedTodayMinutes: 10,
        lockedUntil: fixedNow.subtract(const Duration(hours: 1)),
      );
      final ruleC = buildModel(
        packageName: 'com.app.nativelock',
        appLabel: 'NativeLockApp',
        dailyLimitMinutes: 60,
      );
      await localDataSource.saveRules([ruleA, ruleB, ruleC]);

      final nativeLockedUntil = fixedNow.add(const Duration(days: 5));
      when(() => platformBridge.getNativeLockedRules()).thenAnswer(
        (_) async => <String, DateTime>{
          'com.app.nativelock': nativeLockedUntil,
        },
      );
      when(() => platformBridge.getTodayUsageMinutes(any())).thenAnswer(
        (_) async => <String, int>{
          'com.app.breach': 32,
          'com.app.expired': 10,
          'com.app.nativelock': 5,
        },
      );
      when(() => firebaseDataSource.isAvailable).thenReturn(true);
      when(() => firebaseDataSource.upsertRule(any())).thenAnswer((_) async {});

      final result = await repository.syncUsageAndEvaluateLockouts();

      expect(result.isSuccess, isTrue);
      final synced = result.valueOrNull!;
      expect(synced[0].usedTodayMinutes, 32);
      expect(synced[0].lockedUntil, fixedNow.add(const Duration(days: 3)));
      expect(synced[1].lockedUntil, isNull);
      expect(synced[2].lockedUntil, nativeLockedUntil);
      verify(() => platformBridge.syncRulesToNative(any())).called(1);
    });

    test('syncUsageAndEvaluateLockouts honors 1-minute grace period before locking', () async {
      final ruleGrace = buildModel(
        packageName: 'com.app.grace',
        appLabel: 'GraceApp',
      );
      await localDataSource.saveRules([ruleGrace]);

      when(() => platformBridge.getNativeLockedRules()).thenAnswer(
        (_) async => const <String, DateTime>{},
      );
      when(() => platformBridge.getTodayUsageMinutes(any())).thenAnswer(
        (_) async => const <String, int>{'com.app.grace': 30},
      );

      final duringGrace = await repository.syncUsageAndEvaluateLockouts();
      expect(duringGrace.isSuccess, isTrue);
      expect(duringGrace.valueOrNull!.first.lockedUntil, isNull);

      when(() => platformBridge.getTodayUsageMinutes(any())).thenAnswer(
        (_) async => const <String, int>{'com.app.grace': 31},
      );

      final afterGrace = await repository.syncUsageAndEvaluateLockouts();
      expect(afterGrace.isSuccess, isTrue);
      expect(
        afterGrace.valueOrNull!.first.lockedUntil,
        fixedNow.add(const Duration(days: 3)),
      );
    });

    test('syncUsageAndEvaluateLockouts returns empty list when no local rules exist', () async {
      final result = await repository.syncUsageAndEvaluateLockouts();
      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isEmpty);
    });

    test('activateLockout locks existing rule or returns ValidationFailure when missing', () async {
      final missing = await repository.activateLockout('com.missing.app');
      expect(missing.failureOrNull, isA<ValidationFailure>());

      await localDataSource.upsertRule(buildModel(punishmentDays: 4));
      final locked = await repository.activateLockout('com.instagram.android');

      expect(locked.isSuccess, isTrue);
      expect(
        locked.valueOrNull!.lockedUntil,
        fixedNow.add(const Duration(days: 4)),
      );
    });

    test('getInstalledApps, watchLockoutTriggers, and consumePendingLockout delegate to bridge', () async {
      final trigger = LockoutTrigger(
        packageName: 'com.instagram.android',
        appLabel: 'Instagram',
        lockedUntil: fixedNow.add(const Duration(days: 3)),
      );
      when(() => platformBridge.getInstalledApps()).thenAnswer(
        (_) async => const [
          InstalledAppModel(
            packageName: 'com.instagram.android',
            appLabel: 'Instagram',
          ),
        ],
      );
      when(() => platformBridge.getPendingLockout()).thenAnswer(
        (_) async => trigger,
      );
      when(() => platformBridge.watchLockoutTriggers()).thenAnswer(
        (_) => Stream<LockoutTrigger>.value(trigger),
      );

      final appsResult = await repository.getInstalledApps();
      expect(appsResult.valueOrNull?.length, 1);

      final pendingResult = await repository.consumePendingLockout();
      expect(pendingResult.valueOrNull, trigger);

      expect(await repository.watchLockoutTriggers().first, trigger);
    });
  });
}
