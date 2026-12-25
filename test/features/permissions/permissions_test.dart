import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/exceptions.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/models/monitored_app_rule_model.dart';
import 'package:perdon_por_pasarme/features/permissions/data/datasources/android_platform_bridge_data_source.dart';
import 'package:perdon_por_pasarme/features/permissions/data/repositories/permissions_repository_impl.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/entities/android_permissions_status.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/usecases/get_permissions_status_usecase.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/usecases/open_permission_settings_usecase.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/bloc/permissions_bloc.dart';

final class _MockAndroidPlatformBridge extends Mock
    implements AndroidPlatformBridgeDataSource {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(AndroidPermissionType.usageStats);
  });

  group('AndroidPermissionsStatus entity', () {
    test('computes allGranted, missingCount, isGranted, and copyWith', () {
      const denied = AndroidPermissionsStatus.allDenied();
      expect(denied.allGranted, isFalse);
      expect(denied.missingCount, 6);
      for (final type in AndroidPermissionType.values) {
        if (type == AndroidPermissionType.oemBackground) {
          expect(denied.isGranted(type), isTrue);
        } else {
          expect(denied.isGranted(type), isFalse);
        }
      }

      final partial = denied.copyWith(usageStats: true, camera: true);
      expect(partial.allGranted, isFalse);
      expect(partial.missingCount, 4);
      expect(partial.isGranted(AndroidPermissionType.usageStats), isTrue);
      expect(partial.isGranted(AndroidPermissionType.camera), isTrue);
      expect(partial.isGranted(AndroidPermissionType.accessibility), isFalse);

      final all = partial.copyWith(
        accessibility: true,
        overlay: true,
        batteryOptimizationIgnored: true,
        microphone: true,
      );
      expect(all.allGranted, isTrue);
      expect(all.missingCount, 0);
      expect(all.isGranted(AndroidPermissionType.battery), isTrue);
      expect(all.isGranted(AndroidPermissionType.overlay), isTrue);
      expect(all.isGranted(AndroidPermissionType.microphone), isTrue);
    });
  });

  group('AndroidPlatformBridgeDataSourceImpl via MethodChannel mock', () {
    const channel = MethodChannel(
      AndroidPlatformBridgeDataSourceImpl.methodChannelName,
    );
    const bridge = AndroidPlatformBridgeDataSourceImpl();

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('parses permissions, installed apps, usage, native locks, pending lockout, and sync', () async {
      final epochMs = DateTime(2026, 6, 20).millisecondsSinceEpoch;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            return switch (call.method) {
              'getPermissionsStatus' => <String, Object?>{
                'usageStats': true,
                'accessibility': true,
                'overlay': false,
                'batteryOptimizationIgnored': true,
                'camera': true,
                'microphone': false,
              },
              'openPermissionSettings' => true,
              'getInstalledApps' => <Object?>[
                <String, Object?>{
                  'packageName': 'com.instagram.android',
                  'appLabel': 'Instagram',
                  'isSystemApp': false,
                },
                <String, Object?>{'invalid': true},
              ],
              'getTodayUsageMinutes' => <String, Object?>{
                'com.instagram.android': 27,
                'com.bad.negative': -5,
              },
              'syncRulesToNative' => true,
              'getNativeLockedRules' => <String, Object?>{
                'com.instagram.android': epochMs,
              },
              'getPendingLockout' => <String, Object?>{
                'packageName': 'com.instagram.android',
                'appLabel': 'Instagram',
                'lockedUntilEpochMs': epochMs,
              },
              'startMonitoringService' => true,
              _ => null,
            };
          });

      final status = await bridge.getPermissionsStatus();
      expect(status.usageStats, isTrue);
      expect(status.overlay, isFalse);
      expect(status.missingCount, 2);

      expect(
        await bridge.openPermissionSettings(AndroidPermissionType.overlay),
        isTrue,
      );

      final apps = await bridge.getInstalledApps();
      expect(apps.length, 1);
      expect(apps.first.packageName, 'com.instagram.android');

      expect(await bridge.getTodayUsageMinutes(const []), isEmpty);
      final usage = await bridge.getTodayUsageMinutes(const [
        'com.instagram.android',
      ]);
      expect(usage['com.instagram.android'], 27);
      expect(usage['com.bad.negative'], 0);

      final synced = await bridge.syncRulesToNative([
        MonitoredAppRuleModel(
          packageName: 'com.instagram.android',
          appLabel: 'Instagram',
          dailyLimitMinutes: 30,
          punishmentDays: 3,
          usedTodayMinutes: 10,
          createdAt: DateTime(2026, 6, 15),
        ),
      ]);
      expect(synced, isTrue);

      final lockedMap = await bridge.getNativeLockedRules();
      expect(
        lockedMap['com.instagram.android'],
        DateTime.fromMillisecondsSinceEpoch(epochMs),
      );

      final pending = await bridge.getPendingLockout();
      expect(pending?.packageName, 'com.instagram.android');
      expect(pending?.appLabel, 'Instagram');

      expect(await bridge.startMonitoringService(), isTrue);
    });

    test('maps MissingPluginException and PlatformException to PlatformBridgeException across all methods', () async {
      await expectLater(
        bridge.getPermissionsStatus(),
        throwsA(
          isA<PlatformBridgeException>().having(
            (e) => e.code,
            'code',
            AndroidPlatformBridgeDataSourceImpl.missingPluginCode,
          ),
        ),
      );
      await expectLater(
        bridge.openPermissionSettings(AndroidPermissionType.camera),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.getInstalledApps(),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.getTodayUsageMinutes(const ['com.instagram.android']),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.syncRulesToNative(const []),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.getNativeLockedRules(),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.getPendingLockout(),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.startMonitoringService(),
        throwsA(isA<PlatformBridgeException>()),
      );

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            throw PlatformException(code: 'ERR_NATIVE', message: 'Native fail');
          });

      await expectLater(
        bridge.getPermissionsStatus(),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.openPermissionSettings(AndroidPermissionType.battery),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.getInstalledApps(),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.getTodayUsageMinutes(const ['com.instagram.android']),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.syncRulesToNative(const []),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.getNativeLockedRules(),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.getPendingLockout(),
        throwsA(isA<PlatformBridgeException>()),
      );
      await expectLater(
        bridge.startMonitoringService(),
        throwsA(
          isA<PlatformBridgeException>().having((e) => e.code, 'code', 'ERR_NATIVE'),
        ),
      );
    });

    test('handles null native responses and all AndroidPermissionType keys', () async {
      final seenKeys = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'openPermissionSettings') {
              final args = call.arguments as Map<Object?, Object?>;
              seenKeys.add(args['permission']! as String);
            }
            return null;
          });

      expect(
        await bridge.getPermissionsStatus(),
        const AndroidPermissionsStatus.allDenied(),
      );
      expect(await bridge.getInstalledApps(), isEmpty);
      expect(
        await bridge.getTodayUsageMinutes(const ['com.instagram.android']),
        isEmpty,
      );
      expect(await bridge.syncRulesToNative(const []), isFalse);
      expect(await bridge.getNativeLockedRules(), isEmpty);
      expect(await bridge.getPendingLockout(), isNull);
      expect(await bridge.startMonitoringService(), isFalse);

      for (final type in AndroidPermissionType.values) {
        await bridge.openPermissionSettings(type);
      }
      expect(seenKeys, [
        'usageStats',
        'accessibility',
        'overlay',
        'battery',
        'camera',
        'microphone',
        'oemBackground',
      ]);
    });
  });

  group('PermissionsRepositoryImpl', () {
    late _MockAndroidPlatformBridge bridge;

    setUp(() {
      bridge = _MockAndroidPlatformBridge();
    });

    test('getStatus wraps bridge result and errors', () async {
      const status = AndroidPermissionsStatus(
        usageStats: true,
        accessibility: true,
        overlay: true,
        batteryOptimizationIgnored: true,
        camera: true,
        microphone: true,
      );
      when(() => bridge.getPermissionsStatus()).thenAnswer((_) async => status);

      final repo = PermissionsRepositoryImpl(bridge);
      expect(
        await repo.getStatus(),
        const Success<AndroidPermissionsStatus, Failure>(status),
      );

      when(() => bridge.getPermissionsStatus()).thenThrow(
        const PlatformBridgeException('Bridge down'),
      );
      expect(
        (await repo.getStatus()).failureOrNull,
        isA<PlatformChannelFailure>(),
      );
    });

    test('openPermissionSettings uses runtime requester for camera/mic and falls back to settings', () async {
      var runtimeCalled = false;
      final repo = PermissionsRepositoryImpl(
        bridge,
        requestRuntimePermission: (type) async {
          runtimeCalled = true;
          return type == AndroidPermissionType.camera;
        },
      );

      final camResult = await repo.openPermissionSettings(
        AndroidPermissionType.camera,
      );
      expect(camResult.isSuccess, isTrue);
      expect(runtimeCalled, isTrue);
      verifyNever(() => bridge.openPermissionSettings(any()));

      when(
        () => bridge.openPermissionSettings(AndroidPermissionType.microphone),
      ).thenAnswer((_) async => true);
      final micResult = await repo.openPermissionSettings(
        AndroidPermissionType.microphone,
      );
      expect(micResult.isSuccess, isTrue);
      verify(
        () => bridge.openPermissionSettings(AndroidPermissionType.microphone),
      ).called(1);

      when(
        () => bridge.openPermissionSettings(AndroidPermissionType.overlay),
      ).thenAnswer((_) async => false);
      final failed = await repo.openPermissionSettings(
        AndroidPermissionType.overlay,
      );
      expect(failed.failureOrNull, isA<PlatformChannelFailure>());
    });

    test('ensureMonitoringServiceStarted returns Success or PlatformChannelFailure', () async {
      final repo = PermissionsRepositoryImpl(bridge);
      when(() => bridge.startMonitoringService()).thenAnswer((_) async => true);
      expect((await repo.ensureMonitoringServiceStarted()).isSuccess, isTrue);

      when(() => bridge.startMonitoringService()).thenAnswer((_) async => false);
      expect(
        (await repo.ensureMonitoringServiceStarted()).failureOrNull,
        isA<PlatformChannelFailure>(),
      );
    });
  });

  group('PermissionsBloc', () {
    late _MockAndroidPlatformBridge bridge;
    late PermissionsRepositoryImpl repository;

    const grantedStatus = AndroidPermissionsStatus(
      usageStats: true,
      accessibility: true,
      overlay: true,
      batteryOptimizationIgnored: true,
      camera: true,
      microphone: true,
    );

    setUp(() {
      bridge = _MockAndroidPlatformBridge();
      repository = PermissionsRepositoryImpl(bridge);
    });

    PermissionsBloc buildBloc() {
      return PermissionsBloc(
        getPermissionsStatus: GetPermissionsStatusUseCase(repository),
        openPermissionSettings: OpenPermissionSettingsUseCase(repository),
      );
    }

    blocTest<PermissionsBloc, PermissionsState>(
      'emits [loading, loaded] on PermissionsStatusRequested success',
      build: () {
        when(() => bridge.getPermissionsStatus()).thenAnswer(
          (_) async => grantedStatus,
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const PermissionsStatusRequested()),
      expect: () => const <PermissionsState>[
        PermissionsState(loadStatus: PermissionsLoadStatus.loading),
        PermissionsState(
          loadStatus: PermissionsLoadStatus.loaded,
          permissions: grantedStatus,
        ),
      ],
    );

    blocTest<PermissionsBloc, PermissionsState>(
      'emits [loading, failure] on PermissionsStatusRequested error',
      build: () {
        when(() => bridge.getPermissionsStatus()).thenThrow(
          const PlatformBridgeException('Channel error'),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const PermissionsStatusRequested()),
      expect: () => const <PermissionsState>[
        PermissionsState(loadStatus: PermissionsLoadStatus.loading),
        PermissionsState(
          loadStatus: PermissionsLoadStatus.failure,
          errorMessage: 'Channel error',
        ),
      ],
    );

    blocTest<PermissionsBloc, PermissionsState>(
      're-fetches permissions after PermissionSettingRequested succeeds',
      build: () {
        when(
          () => bridge.openPermissionSettings(AndroidPermissionType.usageStats),
        ).thenAnswer((_) async => true);
        when(() => bridge.getPermissionsStatus()).thenAnswer(
          (_) async => grantedStatus,
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const PermissionSettingRequested(AndroidPermissionType.usageStats),
      ),
      expect: () => const <PermissionsState>[
        PermissionsState(loadStatus: PermissionsLoadStatus.loading),
        PermissionsState(
          loadStatus: PermissionsLoadStatus.loaded,
          permissions: grantedStatus,
        ),
      ],
    );

    blocTest<PermissionsBloc, PermissionsState>(
      'emits errorMessage when PermissionSettingRequested fails',
      build: () {
        when(
          () => bridge.openPermissionSettings(AndroidPermissionType.overlay),
        ).thenAnswer((_) async => false);
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const PermissionSettingRequested(AndroidPermissionType.overlay),
      ),
      expect: () => const <PermissionsState>[
        PermissionsState(
          errorMessage: 'Could not open Android settings for overlay',
        ),
      ],
    );
  });
}
