import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/entities/android_permissions_status.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/repositories/permissions_repository.dart';

final class GetPermissionsStatusUseCase
    implements UseCase<AndroidPermissionsStatus, NoParams> {
  final PermissionsRepository _repository;

  const GetPermissionsStatusUseCase(this._repository);

  @override
  Future<Result<AndroidPermissionsStatus, Failure>> call(NoParams params) {
    return _repository.getStatus();
  }
}
