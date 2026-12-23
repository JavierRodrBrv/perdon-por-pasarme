import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/entities/android_permissions_status.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/repositories/permissions_repository.dart';

final class OpenPermissionSettingsUseCase
    implements UseCase<void, AndroidPermissionType> {
  final PermissionsRepository _repository;

  const OpenPermissionSettingsUseCase(this._repository);

  @override
  Future<Result<void, Failure>> call(AndroidPermissionType params) {
    return _repository.openPermissionSettings(params);
  }
}
