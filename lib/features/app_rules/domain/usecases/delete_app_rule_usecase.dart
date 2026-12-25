import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/repositories/app_rules_repository.dart';

final class DeleteAppRuleUseCase implements UseCase<void, String> {
  final AppRulesRepository _repository;
  final DateTime Function() _now;

  const DeleteAppRuleUseCase(
    this._repository, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  @override
  Future<Result<void, Failure>> call(String params) async {
    final packageName = params.trim();
    final failure = await _validateDeletable(packageName);
    if (failure != null) {
      return Err<void, Failure>(failure);
    }
    return _repository.deleteRule(packageName);
  }

  Future<Failure?> _validateDeletable(String packageName) async {
    if (packageName.isEmpty) {
      return const ValidationFailure('Package name cannot be empty');
    }
    final rulesResult = await _repository.getRules();
    return rulesResult.fold(
      (failure) => failure,
      (rules) => _findLockoutFailure(rules, packageName),
    );
  }

  Failure? _findLockoutFailure(
    List<MonitoredAppRule> rules,
    String packageName,
  ) {
    final now = _now();
    for (final rule in rules) {
      if (rule.packageName == packageName &&
          (rule.isLockedAt(now) || rule.usedTodayMinutes > 0)) {
        return LockoutActiveFailure(
          'Cannot delete rule for ${rule.appLabel} while lockout or daily usage is active',
        );
      }
    }
    return null;
  }
}
