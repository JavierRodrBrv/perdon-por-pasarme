import 'dart:async';

import 'package:flutter/services.dart';
import 'package:perdon_por_pasarme/core/error/exceptions.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/models/installed_app_model.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/models/monitored_app_rule_model.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/lockout_trigger.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/entities/android_permissions_status.dart';

abstract interface class AndroidPlatformBridgeDataSource {
  Future<AndroidPermissionsStatus> getPermissionsStatus();

  Future<bool> openPermissionSettings(AndroidPermissionType type);

  Future<List<InstalledAppModel>> getInstalledApps();

  Future<Map<String, int>> getTodayUsageMinutes(List<String> packageNames);

  Future<bool> syncRulesToNative(List<MonitoredAppRuleModel> rules);

  Future<Map<String, DateTime>> getNativeLockedRules();

  Future<LockoutTrigger?> getPendingLockout();

  Future<bool> startMonitoringService();

  Future<bool> exitToHome();

  Future<String?> getDeviceId();

  Future<bool> shareApologyVideo({
    required String filePath,
    required String appLabel,
  });

  Future<bool> saveApologyVideoToDevice({
    required String filePath,
    required String appLabel,
  });

  Stream<LockoutTrigger> watchLockoutTriggers();
}

final class AndroidPlatformBridgeDataSourceImpl
    implements AndroidPlatformBridgeDataSource {
  static const String methodChannelName = 'com.perdonporpasarme/blocker';
  static const String eventChannelName = 'com.perdonporpasarme/lockout_events';
  static const String missingPluginCode = 'MISSING_PLUGIN';

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;

  const AndroidPlatformBridgeDataSourceImpl({
    this._methodChannel = const MethodChannel(methodChannelName),
    this._eventChannel = const EventChannel(eventChannelName),
  });

  @override
  Future<AndroidPermissionsStatus> getPermissionsStatus() async {
    try {
      final raw = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
        'getPermissionsStatus',
      );
      if (raw == null) {
        return const AndroidPermissionsStatus.allDenied();
      }
      return AndroidPermissionsStatus(
        usageStats: raw['usageStats'] == true,
        accessibility: raw['accessibility'] == true,
        overlay: raw['overlay'] == true,
        batteryOptimizationIgnored: raw['batteryOptimizationIgnored'] == true,
        camera: raw['camera'] == true,
        microphone: raw['microphone'] == true,
        isXiaomiFamily: raw['isXiaomiFamily'] == true,
      );
    } on MissingPluginException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Native permissions channel is unavailable',
        code: missingPluginCode,
      );
    } on PlatformException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Failed to read Android permissions status',
        code: error.code,
      );
    }
  }

  @override
  Future<bool> openPermissionSettings(AndroidPermissionType type) async {
    try {
      final opened = await _methodChannel.invokeMethod<bool>(
        'openPermissionSettings',
        <String, Object?>{'permission': _permissionKey(type)},
      );
      return opened ?? false;
    } on MissingPluginException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Native settings channel is unavailable',
        code: missingPluginCode,
      );
    } on PlatformException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Failed to open Android permission settings',
        code: error.code,
      );
    }
  }

  @override
  Future<List<InstalledAppModel>> getInstalledApps() async {
    try {
      final rawList = await _methodChannel.invokeMethod<List<Object?>>(
        'getInstalledApps',
      );
      if (rawList == null) {
        return const <InstalledAppModel>[];
      }
      final apps = <InstalledAppModel>[];
      for (final item in rawList) {
        if (item is Map<Object?, Object?>) {
          try {
            apps.add(InstalledAppModel.fromPlatformMap(item));
          } on FormatException {
            continue;
          }
        }
      }
      return apps;
    } on MissingPluginException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Native installed apps channel is unavailable',
        code: missingPluginCode,
      );
    } on PlatformException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Failed to fetch installed Android apps',
        code: error.code,
      );
    }
  }

  @override
  Future<Map<String, int>> getTodayUsageMinutes(
    List<String> packageNames,
  ) async {
    if (packageNames.isEmpty) {
      return const <String, int>{};
    }
    try {
      final raw = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
        'getTodayUsageMinutes',
        <String, Object?>{'packageNames': packageNames},
      );
      if (raw == null) {
        return const <String, int>{};
      }
      final usage = <String, int>{};
      for (final entry in raw.entries) {
        final key = entry.key;
        final value = entry.value;
        if (key is String && key.trim().isNotEmpty && value is num) {
          final minutes = value.toInt();
          usage[key.trim()] = minutes < 0 ? 0 : minutes;
        }
      }
      return usage;
    } on MissingPluginException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Native usage stats channel is unavailable',
        code: missingPluginCode,
      );
    } on PlatformException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Failed to query Android usage stats',
        code: error.code,
      );
    }
  }

  @override
  Future<bool> syncRulesToNative(List<MonitoredAppRuleModel> rules) async {
    try {
      final payload = rules.map((rule) => rule.toNativeMap()).toList();
      final synced = await _methodChannel.invokeMethod<bool>(
        'syncRulesToNative',
        <String, Object?>{'rules': payload},
      );
      return synced ?? false;
    } on MissingPluginException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Native rule sync channel is unavailable',
        code: missingPluginCode,
      );
    } on PlatformException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Failed to sync rules to Android blocker engine',
        code: error.code,
      );
    }
  }

  @override
  Future<Map<String, DateTime>> getNativeLockedRules() async {
    try {
      final raw = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
        'getNativeLockedRules',
      );
      if (raw == null) {
        return const <String, DateTime>{};
      }
      final locked = <String, DateTime>{};
      for (final entry in raw.entries) {
        final key = entry.key;
        final value = entry.value;
        if (key is String &&
            key.trim().isNotEmpty &&
            value is num &&
            value > 0) {
          locked[key.trim()] = DateTime.fromMillisecondsSinceEpoch(
            value.toInt(),
          );
        }
      }
      return locked;
    } on MissingPluginException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Native locked rules channel is unavailable',
        code: missingPluginCode,
      );
    } on PlatformException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Failed to read native locked rules',
        code: error.code,
      );
    }
  }

  @override
  Future<LockoutTrigger?> getPendingLockout() async {
    try {
      final raw = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
        'getPendingLockout',
      );
      if (raw == null) {
        return null;
      }
      return _parseLockoutTrigger(raw);
    } on MissingPluginException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Native pending lockout channel is unavailable',
        code: missingPluginCode,
      );
    } on PlatformException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Failed to fetch pending lockout trigger',
        code: error.code,
      );
    }
  }

  @override
  Future<bool> startMonitoringService() async {
    try {
      final started = await _methodChannel.invokeMethod<bool>(
        'startMonitoringService',
      );
      return started ?? false;
    } on MissingPluginException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Native monitoring service channel is unavailable',
        code: missingPluginCode,
      );
    } on PlatformException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Failed to start Android monitoring service',
        code: error.code,
      );
    }
  }

  @override
  Future<String?> getDeviceId() async {
    try {
      final raw = await _methodChannel.invokeMethod<String>('getDeviceId');
      final trimmed = raw?.trim();
      return (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<bool> shareApologyVideo({
    required String filePath,
    required String appLabel,
  }) async {
    try {
      final shared = await _methodChannel.invokeMethod<bool>(
        'shareApologyVideo',
        <String, Object?>{'filePath': filePath, 'appLabel': appLabel},
      );
      return shared ?? false;
    } on MissingPluginException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Native share channel is unavailable',
        code: missingPluginCode,
      );
    } on PlatformException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Failed to share apology video',
        code: error.code,
      );
    }
  }

  @override
  Future<bool> saveApologyVideoToDevice({
    required String filePath,
    required String appLabel,
  }) async {
    try {
      final saved = await _methodChannel.invokeMethod<bool>(
        'saveApologyVideoToDevice',
        <String, Object?>{'filePath': filePath, 'appLabel': appLabel},
      );
      return saved ?? false;
    } on MissingPluginException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Native save channel is unavailable',
        code: missingPluginCode,
      );
    } on PlatformException catch (error) {
      throw PlatformBridgeException(
        error.message ?? 'Failed to save apology video to device',
        code: error.code,
      );
    }
  }

  @override
  Future<bool> exitToHome() async {
    try {
      final exited = await _methodChannel.invokeMethod<bool>('exitToHome');
      return exited ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Stream<LockoutTrigger> watchLockoutTriggers() {
    try {
      return _eventChannel.receiveBroadcastStream().transform(
        StreamTransformer<dynamic, LockoutTrigger>.fromHandlers(
          handleData: (dynamic event, EventSink<LockoutTrigger> sink) {
            if (event is Map<Object?, Object?>) {
              final trigger = _parseLockoutTrigger(event);
              if (trigger != null) {
                sink.add(trigger);
              }
            }
          },
          handleError: (
            Object error,
            StackTrace stackTrace,
            EventSink<LockoutTrigger> sink,
          ) {
            if (error is MissingPluginException || error is PlatformException) {
              return;
            }
            sink.addError(
              PlatformBridgeException(error.toString()),
              stackTrace,
            );
          },
        ),
      );
    } on MissingPluginException {
      return const Stream<LockoutTrigger>.empty();
    } on PlatformException {
      return const Stream<LockoutTrigger>.empty();
    }
  }

  String _permissionKey(AndroidPermissionType type) {
    return switch (type) {
      AndroidPermissionType.usageStats => 'usageStats',
      AndroidPermissionType.accessibility => 'accessibility',
      AndroidPermissionType.overlay => 'overlay',
      AndroidPermissionType.battery => 'battery',
      AndroidPermissionType.camera => 'camera',
      AndroidPermissionType.microphone => 'microphone',
      AndroidPermissionType.oemBackground => 'oemBackground',
    };
  }

  LockoutTrigger? _parseLockoutTrigger(Map<Object?, Object?> map) {
    final rawPackage = map['packageName'];
    final packageName = rawPackage is String ? rawPackage.trim() : '';
    if (packageName.isEmpty) {
      return null;
    }

    final rawLabel = map['appLabel'];
    final trimmedLabel = rawLabel is String ? rawLabel.trim() : '';
    final appLabel = trimmedLabel.isNotEmpty ? trimmedLabel : packageName;

    final rawEpoch = map['lockedUntilEpochMs'];
    final DateTime lockedUntil = rawEpoch is num && rawEpoch > 0
        ? DateTime.fromMillisecondsSinceEpoch(rawEpoch.toInt())
        : DateTime.now();

    return LockoutTrigger(
      packageName: packageName,
      appLabel: appLabel,
      lockedUntil: lockedUntil,
      isQuotaReachedNotice: map['isQuotaReachedNotice'] == true,
    );
  }
}
