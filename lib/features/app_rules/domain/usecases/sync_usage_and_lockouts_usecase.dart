import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/repositories/app_rules_repository.dart';

final class SyncUsageAndLockoutsUseCase
    implements UseCase<List<MonitoredAppRule>, NoParams> {
  final AppRulesRepository _repository;

  const SyncUsageAndLockoutsUseCase(this._repository);

  @override
  Future<Result<List<MonitoredAppRule>, Failure>> call(NoParams params) {
    return _repository.syncUsageAndEvaluateLockouts();
  }
}
