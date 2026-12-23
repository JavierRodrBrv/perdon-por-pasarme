import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/exceptions.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/security/log_sanitizer.dart';

abstract final class ErrorMapper {
  static Failure mapException(Object error) {
    if (error is Failure) {
      return error;
    }
    if (error is ServerException) {
      return ServerFailure(
        LogSanitizer.sanitize(error.message),
        code: error.code ?? 'SERVER_ERROR',
      );
    }
    if (error is NetworkException) {
      return NetworkFailure(
        LogSanitizer.sanitize(error.message),
        code: error.code ?? 'NETWORK_ERROR',
      );
    }
    if (error is CacheException) {
      return CacheFailure(
        LogSanitizer.sanitize(error.message),
        code: error.code ?? 'CACHE_ERROR',
      );
    }
    if (error is PermissionException) {
      return PermissionFailure(
        LogSanitizer.sanitize(error.message),
        code: error.code ?? 'PERMISSION_DENIED',
      );
    }
    if (error is PlatformBridgeException) {
      return PlatformChannelFailure(
        LogSanitizer.sanitize(error.message),
        code: error.code ?? 'PLATFORM_CHANNEL_ERROR',
      );
    }
    if (error is CameraHardwareException) {
      return CameraFailure(
        LogSanitizer.sanitize(error.message),
        code: error.code ?? 'CAMERA_ERROR',
      );
    }
    if (error is LocalStorageException) {
      return StorageFailure(
        LogSanitizer.sanitize(error.message),
        code: error.code ?? 'STORAGE_ERROR',
      );
    }
    if (error is AuthException) {
      return AuthFailure(
        LogSanitizer.sanitize(error.message),
        code: error.code ?? 'AUTH_ERROR',
      );
    }
    if (error is FormatException) {
      return CacheFailure(LogSanitizer.sanitize(error.message));
    }
    if (error is ArgumentError) {
      return ValidationFailure(LogSanitizer.sanitize(error.toString()));
    }
    return UnknownFailure(LogSanitizer.sanitize(error.toString()));
  }

  static Future<Result<T, Failure>> guard<T>(
    Future<T> Function() action,
  ) async {
    try {
      final result = await action();
      return Success<T, Failure>(result);
    } catch (error) {
      return Err<T, Failure>(mapException(error));
    }
  }
}
