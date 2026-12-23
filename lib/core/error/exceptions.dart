abstract class AppException implements Exception {
  final String message;
  final String? code;

  const AppException(this.message, {this.code});

  @override
  String toString() => '$runtimeType(code: $code, message: $message)';
}

final class ServerException extends AppException {
  const ServerException(super.message, {super.code});
}

final class NetworkException extends AppException {
  const NetworkException(super.message, {super.code});
}

final class CacheException extends AppException {
  const CacheException(super.message, {super.code});
}

final class PermissionException extends AppException {
  const PermissionException(super.message, {super.code});
}

final class PlatformBridgeException extends AppException {
  const PlatformBridgeException(super.message, {super.code});
}

final class CameraHardwareException extends AppException {
  const CameraHardwareException(super.message, {super.code});
}

final class LocalStorageException extends AppException {
  const LocalStorageException(super.message, {super.code});
}

final class AuthException extends AppException {
  const AuthException(super.message, {super.code});
}
