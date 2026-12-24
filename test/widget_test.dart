import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perdon_por_pasarme/app/app.dart';
import 'package:perdon_por_pasarme/app/injection.dart';
import 'package:perdon_por_pasarme/features/permissions/data/datasources/android_platform_bridge_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const blockerChannel = MethodChannel(
    AndroidPlatformBridgeDataSourceImpl.methodChannelName,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await configureDependencies(
      sharedPreferences: prefs,
      firebaseReady: false,
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(blockerChannel, (call) async {
          return switch (call.method) {
            'getPermissionsStatus' => <String, Object?>{
              'usageStats': true,
              'accessibility': true,
              'overlay': true,
              'batteryOptimizationIgnored': true,
              'camera': true,
              'microphone': true,
            },
            'getInstalledApps' => <Object?>[],
            'getTodayUsageMinutes' => <String, Object?>{},
            'syncRulesToNative' => true,
            'getNativeLockedRules' => <String, Object?>{},
            'getPendingLockout' => null,
            'startMonitoringService' => true,
            _ => null,
          };
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(blockerChannel, null);
    await sl.reset();
  });

  testWidgets('PerdonPorPasarmeApp boots cleanly and navigates between all 3 dock branches', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    tester.platformDispatcher.localesTestValue = const <Locale>[Locale('es')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(const PerdonPorPasarmeApp());
    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Control'), findsOneWidget);
    expect(find.text('Reglas'), findsOneWidget);
    expect(find.text('Disculpas'), findsOneWidget);

    // Navigate to Rules tab
    await tester.tap(find.text('Reglas'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Configurar regla'), findsOneWidget);

    // Navigate to Gallery tab
    await tester.tap(find.text('Disculpas'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Mis disculpas'), findsOneWidget);

    // Navigate back to Control tab
    await tester.tap(find.text('Control'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Apps supervisadas'), findsOneWidget);
  });
}
