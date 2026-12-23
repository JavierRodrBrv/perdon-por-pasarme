import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/repositories/app_rules_repository.dart';

final class SaveAppRuleUseCase
    implements UseCase<MonitoredAppRule, MonitoredAppRule> {
  final AppRulesRepository _repository;

  const SaveAppRuleUseCase(this._repository);

  @override
  Future<Result<MonitoredAppRule, Failure>> call(
    MonitoredAppRule params,
  ) async {
    final failure = _validateRule(params);
    if (failure != null) {
      return Err<MonitoredAppRule, Failure>(failure);
    }
    return _repository.saveRule(params);
  }

  ValidationFailure? _validateRule(MonitoredAppRule rule) {
    if (rule.packageName.trim().isEmpty || rule.appLabel.trim().isEmpty) {
      return const ValidationFailure('App package name and label are required');
    }
    if (rule.dailyLimitMinutes < MonitoredAppRule.minDailyLimitMinutes) {
      return const ValidationFailure('Daily limit must be at least 1 minute');
    }
    if (rule.punishmentDays < MonitoredAppRule.minPunishmentDays) {
      return const ValidationFailure(
        'Punishment duration must be at least 1 day',
      );
    }
    return null;
  }
}
