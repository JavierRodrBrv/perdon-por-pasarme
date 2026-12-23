import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/installed_app.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/lockout_trigger.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';

abstract interface class AppRulesRepository {
  Future<Result<List<MonitoredAppRule>, Failure>> getRules();

  Future<Result<MonitoredAppRule, Failure>> saveRule(MonitoredAppRule rule);

  Future<Result<void, Failure>> deleteRule(String packageName);

  Future<Result<List<InstalledApp>, Failure>> getInstalledApps();

  Future<Result<List<MonitoredAppRule>, Failure>>
      syncUsageAndEvaluateLockouts();

  Stream<LockoutTrigger> watchLockoutTriggers();

  Future<Result<LockoutTrigger?, Failure>> consumePendingLockout();

  Future<Result<MonitoredAppRule, Failure>> activateLockout(String packageName);
}
