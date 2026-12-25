import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/installed_app.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/lockout_trigger.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';

enum AppRulesStatus { initial, loading, loaded, saving, failure }

enum AppRulesFeedbackType { none, saved, deleted, lockoutProtected, error }

final class AppRulesState extends Equatable {
  final AppRulesStatus status;
  final List<MonitoredAppRule> rules;
  final List<InstalledApp> installedApps;
  final bool loadingInstalledApps;
  final String? draftPackageName;
  final String? draftAppLabel;
  final int draftDailyLimitMinutes;
  final int draftPunishmentDays;
  final int draftUsedTodayMinutes;
  final DateTime? draftLockedUntil;
  final DateTime? draftCreatedAt;
  final bool editingExistingRule;
  final LockoutTrigger? pendingLockoutTrigger;
  final AppRulesFeedbackType feedbackType;
  final String? errorMessage;

  const AppRulesState({
    this.status = AppRulesStatus.initial,
    this.rules = const <MonitoredAppRule>[],
    this.installedApps = const <InstalledApp>[],
    this.loadingInstalledApps = false,
    this.draftPackageName,
    this.draftAppLabel,
    this.draftDailyLimitMinutes = MonitoredAppRule.defaultDailyLimitMinutes,
    this.draftPunishmentDays = MonitoredAppRule.defaultPunishmentDays,
    this.draftUsedTodayMinutes = 0,
    this.draftLockedUntil,
    this.draftCreatedAt,
    this.editingExistingRule = false,
    this.pendingLockoutTrigger,
    this.feedbackType = AppRulesFeedbackType.none,
    this.errorMessage,
  });

  bool get hasDraftApp =>
      (draftPackageName?.trim().isNotEmpty ?? false) &&
      (draftAppLabel?.trim().isNotEmpty ?? false);

  Uint8List? iconForPackage(String? packageName) {
    if (packageName == null || packageName.isEmpty) {
      return null;
    }
    for (final app in installedApps) {
      if (app.packageName == packageName) {
        return app.iconBytes;
      }
    }
    return null;
  }

  bool isDraftLockedAt(DateTime now) {
    final until = draftLockedUntil;
    return until != null && now.isBefore(until);
  }

  bool isDraftEditLockedAt(DateTime now) =>
      isDraftLockedAt(now) ||
      (editingExistingRule && draftUsedTodayMinutes > 0);

  MonitoredAppRule toDraftRule() {
    return MonitoredAppRule(
      packageName: draftPackageName ?? '',
      appLabel: draftAppLabel ?? '',
      dailyLimitMinutes: draftDailyLimitMinutes,
      punishmentDays: draftPunishmentDays,
      usedTodayMinutes: draftUsedTodayMinutes,
      lockedUntil: draftLockedUntil,
      createdAt: draftCreatedAt ?? DateTime.now(),
    );
  }

  AppRulesState withDraftFromRule(MonitoredAppRule? rule) {
    return copyWith(
      draftPackageName: rule?.packageName,
      draftAppLabel: rule?.appLabel,
      clearDraftApp: rule == null,
      draftDailyLimitMinutes:
          rule?.dailyLimitMinutes ?? MonitoredAppRule.defaultDailyLimitMinutes,
      draftPunishmentDays:
          rule?.punishmentDays ?? MonitoredAppRule.defaultPunishmentDays,
      draftUsedTodayMinutes: rule?.usedTodayMinutes ?? 0,
      draftLockedUntil: rule?.lockedUntil,
      clearDraftLockedUntil: rule?.lockedUntil == null,
      draftCreatedAt: rule?.createdAt,
      clearDraftCreatedAt: rule == null,
      editingExistingRule: rule != null,
      feedbackType: AppRulesFeedbackType.none,
      clearError: true,
    );
  }

  AppRulesState withUpsertedRule(MonitoredAppRule saved) {
    final updated = [
      for (final rule in rules)
        if (rule.packageName != saved.packageName) rule,
      saved,
    ];
    return copyWith(
      status: AppRulesStatus.loaded,
      rules: updated,
      draftPackageName: saved.packageName,
      draftAppLabel: saved.appLabel,
      draftDailyLimitMinutes: saved.dailyLimitMinutes,
      draftPunishmentDays: saved.punishmentDays,
      draftUsedTodayMinutes: saved.usedTodayMinutes,
      draftLockedUntil: saved.lockedUntil,
      clearDraftLockedUntil: saved.lockedUntil == null,
      draftCreatedAt: saved.createdAt,
      editingExistingRule: true,
      feedbackType: AppRulesFeedbackType.saved,
      clearError: true,
    );
  }

  AppRulesState withManualLockoutRule(MonitoredAppRule lockedRule) {
    final trigger = LockoutTrigger(
      packageName: lockedRule.packageName,
      appLabel: lockedRule.appLabel,
      lockedUntil:
          lockedRule.lockedUntil ??
          DateTime.now().add(Duration(days: lockedRule.punishmentDays)),
    );
    return withUpsertedRule(lockedRule).copyWith(
      pendingLockoutTrigger: trigger,
      feedbackType: AppRulesFeedbackType.none,
    );
  }

  AppRulesState withDeletedRule(String packageName) {
    final remaining = rules
        .where((rule) => rule.packageName != packageName)
        .toList(growable: false);
    return copyWith(
      status: AppRulesStatus.loaded,
      rules: remaining,
      clearDraftApp: true,
      draftDailyLimitMinutes: MonitoredAppRule.defaultDailyLimitMinutes,
      draftPunishmentDays: MonitoredAppRule.defaultPunishmentDays,
      draftUsedTodayMinutes: 0,
      clearDraftLockedUntil: true,
      clearDraftCreatedAt: true,
      editingExistingRule: false,
      feedbackType: AppRulesFeedbackType.deleted,
      clearError: true,
    );
  }

  AppRulesState copyWith({
    AppRulesStatus? status,
    List<MonitoredAppRule>? rules,
    List<InstalledApp>? installedApps,
    bool? loadingInstalledApps,
    String? draftPackageName,
    String? draftAppLabel,
    bool clearDraftApp = false,
    int? draftDailyLimitMinutes,
    int? draftPunishmentDays,
    int? draftUsedTodayMinutes,
    DateTime? draftLockedUntil,
    bool clearDraftLockedUntil = false,
    DateTime? draftCreatedAt,
    bool clearDraftCreatedAt = false,
    bool? editingExistingRule,
    LockoutTrigger? pendingLockoutTrigger,
    bool clearPendingLockout = false,
    AppRulesFeedbackType? feedbackType,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AppRulesState(
      status: status ?? this.status,
      rules: rules ?? this.rules,
      installedApps: installedApps ?? this.installedApps,
      loadingInstalledApps: loadingInstalledApps ?? this.loadingInstalledApps,
      draftPackageName: clearDraftApp
          ? null
          : (draftPackageName ?? this.draftPackageName),
      draftAppLabel: clearDraftApp
          ? null
          : (draftAppLabel ?? this.draftAppLabel),
      draftDailyLimitMinutes:
          draftDailyLimitMinutes ?? this.draftDailyLimitMinutes,
      draftPunishmentDays: draftPunishmentDays ?? this.draftPunishmentDays,
      draftUsedTodayMinutes:
          draftUsedTodayMinutes ?? this.draftUsedTodayMinutes,
      draftLockedUntil: clearDraftLockedUntil
          ? null
          : (draftLockedUntil ?? this.draftLockedUntil),
      draftCreatedAt: clearDraftCreatedAt
          ? null
          : (draftCreatedAt ?? this.draftCreatedAt),
      editingExistingRule: editingExistingRule ?? this.editingExistingRule,
      pendingLockoutTrigger: clearPendingLockout
          ? null
          : (pendingLockoutTrigger ?? this.pendingLockoutTrigger),
      feedbackType: feedbackType ?? this.feedbackType,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    rules,
    installedApps,
    loadingInstalledApps,
    draftPackageName,
    draftAppLabel,
    draftDailyLimitMinutes,
    draftPunishmentDays,
    draftUsedTodayMinutes,
    draftLockedUntil,
    draftCreatedAt,
    editingExistingRule,
    pendingLockoutTrigger,
    feedbackType,
    errorMessage,
  ];
}
