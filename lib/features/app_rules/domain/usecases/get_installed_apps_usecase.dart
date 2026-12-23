import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/installed_app.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/repositories/app_rules_repository.dart';

final class GetInstalledAppsUseCase
    implements UseCase<List<InstalledApp>, NoParams> {
  final AppRulesRepository _repository;

  const GetInstalledAppsUseCase(this._repository);

  @override
  Future<Result<List<InstalledApp>, Failure>> call(NoParams params) {
    return _repository.getInstalledApps();
  }
}
