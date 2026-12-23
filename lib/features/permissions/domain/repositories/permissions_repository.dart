import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/entities/android_permissions_status.dart';

abstract interface class PermissionsRepository {
  Future<Result<AndroidPermissionsStatus, Failure>> getStatus();

  Future<Result<void, Failure>> openPermissionSettings(
    AndroidPermissionType type,
  );

  Future<Result<void, Failure>> ensureMonitoringServiceStarted();
}
