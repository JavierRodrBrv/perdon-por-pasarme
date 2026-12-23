import 'package:equatable/equatable.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/installed_app.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/lockout_trigger.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';

sealed class AppRulesEvent extends Equatable {
  const AppRulesEvent();

  @override
  List<Object?> get props => const [];
}

final class AppRulesLoaded extends AppRulesEvent {
  const AppRulesLoaded();
}

final class AppRulesSynced extends AppRulesEvent {
  const AppRulesSynced();
}

final class AppRulesInstalledAppsRequested extends AppRulesEvent {
  const AppRulesInstalledAppsRequested();
}

final class AppRulesDraftInitialized extends AppRulesEvent {
  final MonitoredAppRule? rule;

  const AppRulesDraftInitialized({this.rule});

  @override
  List<Object?> get props => [rule];
}

final class AppRulesDraftAppSelected extends AppRulesEvent {
  final InstalledApp app;

  const AppRulesDraftAppSelected(this.app);

  @override
  List<Object?> get props => [app];
}

final class AppRulesDraftLimitChanged extends AppRulesEvent {
  final int minutes;

  const AppRulesDraftLimitChanged(this.minutes);

  @override
  List<Object?> get props => [minutes];
}

final class AppRulesDraftPunishmentDaysChanged extends AppRulesEvent {
  final int days;

  const AppRulesDraftPunishmentDaysChanged(this.days);

  @override
  List<Object?> get props => [days];
}

final class AppRulesSaved extends AppRulesEvent {
  const AppRulesSaved();
}

final class AppRulesDeleted extends AppRulesEvent {
  final String packageName;

  const AppRulesDeleted(this.packageName);

  @override
  List<Object?> get props => [packageName];
}

final class AppRulesManualLockoutTriggered extends AppRulesEvent {
  final String packageName;

  const AppRulesManualLockoutTriggered(this.packageName);

  @override
  List<Object?> get props => [packageName];
}

final class AppRulesPendingLockoutChecked extends AppRulesEvent {
  const AppRulesPendingLockoutChecked();
}

final class AppRulesLockoutReceived extends AppRulesEvent {
  final LockoutTrigger trigger;

  const AppRulesLockoutReceived(this.trigger);

  @override
  List<Object?> get props => [trigger];
}

final class AppRulesLockoutHandled extends AppRulesEvent {
  const AppRulesLockoutHandled();
}

final class AppRulesFeedbackCleared extends AppRulesEvent {
  const AppRulesFeedbackCleared();
}
