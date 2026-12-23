import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/error_mappers.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/features/permissions/data/datasources/android_platform_bridge_data_source.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/entities/android_permissions_status.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/repositories/permissions_repository.dart';

typedef RuntimePermissionRequester =
    Future<bool> Function(AndroidPermissionType type);

final class PermissionsRepositoryImpl implements PermissionsRepository {
  final AndroidPlatformBridgeDataSource _platformBridge;
  final RuntimePermissionRequester? _requestRuntimePermission;

  const PermissionsRepositoryImpl(
    this._platformBridge, {
    this._requestRuntimePermission,
  });

  @override
  Future<Result<AndroidPermissionsStatus, Failure>> getStatus() {
    return ErrorMapper.guard(_platformBridge.getPermissionsStatus);
  }

  @override
  Future<Result<void, Failure>> openPermissionSettings(
    AndroidPermissionType type,
  ) async {
    try {
      if (_isRuntimePermission(type) && _requestRuntimePermission != null) {
        final handled = await _requestRuntimePermission(type);
        if (handled) {
          return const Success<void, Failure>(null);
        }
      }
      final opened = await _platformBridge.openPermissionSettings(type);
      if (!opened) {
        return Err<void, Failure>(
          PlatformChannelFailure(
            'Could not open Android settings for ${type.name}',
          ),
        );
      }
      return const Success<void, Failure>(null);
    } catch (error) {
      return Err<void, Failure>(ErrorMapper.mapException(error));
    }
  }

  @override
  Future<Result<void, Failure>> ensureMonitoringServiceStarted() async {
    try {
      final started = await _platformBridge.startMonitoringService();
      if (!started) {
        return const Err<void, Failure>(
          PlatformChannelFailure('Monitoring service could not be started'),
        );
      }
      return const Success<void, Failure>(null);
    } catch (error) {
      return Err<void, Failure>(ErrorMapper.mapException(error));
    }
  }

  bool _isRuntimePermission(AndroidPermissionType type) {
    return type == AndroidPermissionType.camera ||
        type == AndroidPermissionType.microphone;
  }
}
