import 'dart:async';

import 'package:perdon_por_pasarme/core/config/app_config.dart';
import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/error_mappers.dart';
import 'package:perdon_por_pasarme/core/error/exceptions.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/datasources/app_rules_firebase_data_source.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/datasources/app_rules_local_data_source.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/models/monitored_app_rule_model.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/installed_app.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/lockout_trigger.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/repositories/app_rules_repository.dart';
import 'package:perdon_por_pasarme/features/permissions/data/datasources/android_platform_bridge_data_source.dart';

final class AppRulesRepositoryImpl implements AppRulesRepository {
  final AppRulesLocalDataSource _localDataSource;
  final AppRulesFirebaseDataSource _firebaseDataSource;
  final AndroidPlatformBridgeDataSource _platformBridge;
  final DateTime Function() _now;

  const AppRulesRepositoryImpl({
    required this._localDataSource,
    required this._firebaseDataSource,
    required this._platformBridge,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  @override
  Future<Result<List<MonitoredAppRule>, Failure>> getRules() async {
    try {
      var localRules = await _localDataSource.getRules();
      if (localRules.isEmpty && _firebaseDataSource.isAvailable) {
        final cloudRules = await _fetchCloudRulesBestEffort();
        if (cloudRules.isNotEmpty) {
          await _localDataSource.saveRules(cloudRules);
          await _syncToNative(cloudRules);
          localRules = cloudRules;
        }
      }
      return Success<List<MonitoredAppRule>, Failure>(
        localRules.map((model) => model.toEntity()).toList(growable: false),
      );
    } catch (error) {
      return Err<List<MonitoredAppRule>, Failure>(
        ErrorMapper.mapException(error),
      );
    }
  }

  @override
  Future<Result<MonitoredAppRule, Failure>> saveRule(
    MonitoredAppRule rule,
  ) async {
    try {
      final now = _now();
      final existingRules = await _localDataSource.getRules();
      for (final existing in existingRules) {
        if (existing.packageName == rule.packageName) {
          final hasActiveLock =
              existing.lockedUntil != null &&
              now.isBefore(existing.lockedUntil!);
          if (hasActiveLock || existing.usedTodayMinutes > 0) {
            return const Err<MonitoredAppRule, Failure>(
              LockoutActiveFailure(
                'Cannot modify an app rule while a lockout or daily usage is active',
              ),
            );
          }
        }
      }

      final nativeLockedMap = await _fetchNativeLockedRules();
      final nativeLockedUntil = nativeLockedMap[rule.packageName];
      if (nativeLockedUntil != null && now.isBefore(nativeLockedUntil)) {
        return const Err<MonitoredAppRule, Failure>(
          LockoutActiveFailure(
            'Cannot modify an app rule while a native lockout is active',
          ),
        );
      }

      final model = MonitoredAppRuleModel.fromEntity(rule);
      final saved = await _localDataSource.upsertRule(model);
      final allRules = await _localDataSource.getRules();
      await _syncToNative(allRules);
      unawaited(_syncRuleToCloudBestEffort(saved));
      return Success<MonitoredAppRule, Failure>(saved.toEntity());
    } catch (error) {
      return Err<MonitoredAppRule, Failure>(ErrorMapper.mapException(error));
    }
  }

  @override
  Future<Result<void, Failure>> deleteRule(String packageName) async {
    try {
      final normalized = packageName.trim();
      await _localDataSource.deleteRule(normalized);
      final remainingRules = await _localDataSource.getRules();
      await _syncToNative(remainingRules);
      unawaited(_deleteRuleFromCloudBestEffort(normalized));
      return const Success<void, Failure>(null);
    } catch (error) {
      return Err<void, Failure>(ErrorMapper.mapException(error));
    }
  }

  @override
  Future<Result<List<InstalledApp>, Failure>> getInstalledApps() {
    return ErrorMapper.guard(() async {
      final models = await _platformBridge.getInstalledApps();
      return models.map((model) => model.toEntity()).toList(growable: false);
    });
  }

  @override
  Future<Result<List<MonitoredAppRule>, Failure>>
  syncUsageAndEvaluateLockouts() async {
    try {
      final localRules = await _localDataSource.getRules();
      if (localRules.isEmpty) {
        return const Success<List<MonitoredAppRule>, Failure>(
          <MonitoredAppRule>[],
        );
      }

      final packageNames = localRules
          .map((rule) => rule.packageName)
          .toList(growable: false);
      final nativeLockedMap = await _fetchNativeLockedRules();
      final usageMap = await _fetchTodayUsageMinutes(packageNames);

      final now = _now();
      final updatedModels = <MonitoredAppRuleModel>[];
      final changedModels = <MonitoredAppRuleModel>[];

      for (final rule in localRules) {
        final usedToday = usageMap[rule.packageName] ?? rule.usedTodayMinutes;

        DateTime? effectiveLockedUntil = rule.lockedUntil;
        if (effectiveLockedUntil != null &&
            !now.isBefore(effectiveLockedUntil)) {
          effectiveLockedUntil = null;
        }

        final nativeLocked = nativeLockedMap[rule.packageName];
        if (nativeLocked != null &&
            now.isBefore(nativeLocked) &&
            (effectiveLockedUntil == null ||
                nativeLocked.isAfter(effectiveLockedUntil))) {
          effectiveLockedUntil = nativeLocked;
        }

        if (effectiveLockedUntil == null &&
            usedToday >= rule.dailyLimitMinutes + AppConfig.gracePeriodMinutes) {
          effectiveLockedUntil = now.add(Duration(days: rule.punishmentDays));
        }

        final updated = rule.copyWith(
          usedTodayMinutes: usedToday,
          lockedUntil: effectiveLockedUntil,
          clearLockedUntil: effectiveLockedUntil == null,
        );
        updatedModels.add(updated);

        final hasChanged =
            updated.usedTodayMinutes != rule.usedTodayMinutes ||
            updated.lockedUntil != rule.lockedUntil;
        if (hasChanged) {
          changedModels.add(updated);
        }
      }

      await _localDataSource.saveRules(updatedModels);
      await _syncToNative(updatedModels);
      if (changedModels.isNotEmpty) {
        unawaited(_syncRulesToCloudBestEffort(changedModels));
      }

      return Success<List<MonitoredAppRule>, Failure>(
        updatedModels.map((model) => model.toEntity()).toList(growable: false),
      );
    } catch (error) {
      return Err<List<MonitoredAppRule>, Failure>(
        ErrorMapper.mapException(error),
      );
    }
  }

  @override
  Stream<LockoutTrigger> watchLockoutTriggers() {
    return _platformBridge.watchLockoutTriggers();
  }

  @override
  Future<Result<LockoutTrigger?, Failure>> consumePendingLockout() {
    return ErrorMapper.guard(_platformBridge.getPendingLockout);
  }

  @override
  Future<Result<MonitoredAppRule, Failure>> activateLockout(
    String packageName,
  ) async {
    try {
      final normalized = packageName.trim();
      final localRules = await _localDataSource.getRules();
      final existingIndex = localRules.indexWhere(
        (rule) => rule.packageName == normalized,
      );
      if (existingIndex < 0) {
        return Err<MonitoredAppRule, Failure>(
          ValidationFailure('No monitored rule found for $normalized'),
        );
      }

      final targetRule = localRules[existingIndex];
      final lockedUntil = _now().add(Duration(days: targetRule.punishmentDays));
      final updatedModel = targetRule.copyWith(lockedUntil: lockedUntil);

      final saved = await _localDataSource.upsertRule(updatedModel);
      final allRules = await _localDataSource.getRules();
      await _syncToNative(allRules);
      unawaited(_syncRuleToCloudBestEffort(saved));

      return Success<MonitoredAppRule, Failure>(saved.toEntity());
    } catch (error) {
      return Err<MonitoredAppRule, Failure>(ErrorMapper.mapException(error));
    }
  }

  Future<void> _syncToNative(List<MonitoredAppRuleModel> rules) async {
    try {
      await _platformBridge.syncRulesToNative(rules);
    } on PlatformBridgeException catch (error) {
      if (error.code == AndroidPlatformBridgeDataSourceImpl.missingPluginCode) {
        return;
      }
      rethrow;
    }
  }

  Future<Map<String, DateTime>> _fetchNativeLockedRules() async {
    try {
      return await _platformBridge.getNativeLockedRules();
    } on PlatformBridgeException catch (error) {
      if (error.code == AndroidPlatformBridgeDataSourceImpl.missingPluginCode) {
        return const <String, DateTime>{};
      }
      rethrow;
    }
  }

  Future<Map<String, int>> _fetchTodayUsageMinutes(
    List<String> packageNames,
  ) async {
    try {
      return await _platformBridge.getTodayUsageMinutes(packageNames);
    } on PlatformBridgeException catch (error) {
      if (error.code == AndroidPlatformBridgeDataSourceImpl.missingPluginCode) {
        return const <String, int>{};
      }
      rethrow;
    }
  }

  Future<List<MonitoredAppRuleModel>> _fetchCloudRulesBestEffort() async {
    try {
      return await _firebaseDataSource.fetchRules();
    } catch (_) {
      return const <MonitoredAppRuleModel>[];
    }
  }

  Future<void> _syncRuleToCloudBestEffort(MonitoredAppRuleModel rule) async {
    if (!_firebaseDataSource.isAvailable) {
      return;
    }
    try {
      await _firebaseDataSource.upsertRule(rule);
    } catch (_) {
      // Best-effort cloud sync must never disrupt offline-first local writes.
    }
  }

  Future<void> _syncRulesToCloudBestEffort(
    List<MonitoredAppRuleModel> rules,
  ) async {
    if (!_firebaseDataSource.isAvailable) {
      return;
    }
    for (final rule in rules) {
      await _syncRuleToCloudBestEffort(rule);
    }
  }

  Future<void> _deleteRuleFromCloudBestEffort(String packageName) async {
    if (!_firebaseDataSource.isAvailable) {
      return;
    }
    try {
      await _firebaseDataSource.deleteRule(packageName);
    } catch (_) {
      // Best-effort cloud delete must never disrupt offline-first local deletes.
    }
  }
}
