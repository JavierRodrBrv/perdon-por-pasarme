import 'dart:convert';

import 'package:perdon_por_pasarme/core/error/exceptions.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/models/monitored_app_rule_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class AppRulesLocalDataSource {
  Future<List<MonitoredAppRuleModel>> getRules();

  Future<void> saveRules(List<MonitoredAppRuleModel> rules);

  Future<MonitoredAppRuleModel> upsertRule(MonitoredAppRuleModel rule);

  Future<void> deleteRule(String packageName);
}

final class AppRulesLocalDataSourceImpl implements AppRulesLocalDataSource {
  static const String storageKey = 'monitored_app_rules_v1';

  final SharedPreferences _preferences;

  const AppRulesLocalDataSourceImpl(this._preferences);

  @override
  Future<List<MonitoredAppRuleModel>> getRules() async {
    try {
      final rawJson = _preferences.getString(storageKey);
      if (rawJson == null || rawJson.trim().isEmpty) {
        return const <MonitoredAppRuleModel>[];
      }

      final Object? decoded = jsonDecode(rawJson);
      if (decoded is! List<Object?>) {
        throw const CacheException(
          'Stored app rules payload has an invalid format',
          code: 'INVALID_RULES_CACHE',
        );
      }

      final rules = <MonitoredAppRuleModel>[];
      for (final item in decoded) {
        if (item is Map<Object?, Object?>) {
          final map = <String, Object?>{};
          for (final entry in item.entries) {
            if (entry.key is String) {
              map[entry.key! as String] = entry.value;
            }
          }
          rules.add(MonitoredAppRuleModel.fromJson(map));
        }
      }
      return rules;
    } on CacheException {
      rethrow;
    } on FormatException catch (error) {
      throw CacheException(
        'Failed to parse cached app rules: ${error.message}',
        code: 'RULES_PARSE_ERROR',
      );
    } catch (error) {
      throw CacheException(
        'Failed to read cached app rules: $error',
        code: 'RULES_READ_ERROR',
      );
    }
  }

  @override
  Future<void> saveRules(List<MonitoredAppRuleModel> rules) async {
    try {
      final encoded = jsonEncode(
        rules.map((rule) => rule.toJson()).toList(growable: false),
      );
      final saved = await _preferences.setString(storageKey, encoded);
      if (!saved) {
        throw const CacheException(
          'Failed to persist app rules to local storage',
          code: 'RULES_WRITE_ERROR',
        );
      }
    } on CacheException {
      rethrow;
    } catch (error) {
      throw CacheException(
        'Failed to write cached app rules: $error',
        code: 'RULES_WRITE_ERROR',
      );
    }
  }

  @override
  Future<MonitoredAppRuleModel> upsertRule(MonitoredAppRuleModel rule) async {
    final current = List<MonitoredAppRuleModel>.of(await getRules());
    final existingIndex = current.indexWhere(
      (item) => item.packageName == rule.packageName,
    );
    if (existingIndex >= 0) {
      current[existingIndex] = rule;
    } else {
      current.add(rule);
    }
    await saveRules(current);
    return rule;
  }

  @override
  Future<void> deleteRule(String packageName) async {
    final current = List<MonitoredAppRuleModel>.of(await getRules());
    current.removeWhere((item) => item.packageName == packageName);
    await saveRules(current);
  }
}
