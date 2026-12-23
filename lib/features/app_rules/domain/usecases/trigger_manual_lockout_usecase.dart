import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/repositories/app_rules_repository.dart';

final class TriggerManualLockoutUseCase
    implements UseCase<MonitoredAppRule, String> {
  final AppRulesRepository _repository;

  const TriggerManualLockoutUseCase(this._repository);

  @override
  Future<Result<MonitoredAppRule, Failure>> call(String params) async {
    final packageName = params.trim();
    if (packageName.isEmpty) {
      return const Err<MonitoredAppRule, Failure>(
        ValidationFailure('Package name cannot be empty'),
      );
    }
    return _repository.activateLockout(packageName);
  }
}
