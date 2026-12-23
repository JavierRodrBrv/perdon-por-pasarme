import 'package:equatable/equatable.dart';

enum FailureSeverity { info, warning, error, critical }

abstract class Failure extends Equatable {
  final String message;
  final String? code;
  final FailureSeverity severity;

  const Failure(
    this.message, {
    this.code,
    this.severity = FailureSeverity.error,
  });

  @override
  List<Object?> get props => [message, code, severity];
}

final class NetworkFailure extends Failure {
  const NetworkFailure(
    super.message, {
    super.code = 'NETWORK_ERROR',
    super.severity = FailureSeverity.warning,
  });
}

final class ServerFailure extends Failure {
  const ServerFailure(
    super.message, {
    super.code = 'SERVER_ERROR',
    super.severity = FailureSeverity.error,
  });
}

final class CacheFailure extends Failure {
  const CacheFailure(
    super.message, {
    super.code = 'CACHE_ERROR',
    super.severity = FailureSeverity.error,
  });
}

final class ValidationFailure extends Failure {
  const ValidationFailure(
    super.message, {
    super.code = 'VALIDATION_ERROR',
    super.severity = FailureSeverity.warning,
  });
}

final class PermissionFailure extends Failure {
  const PermissionFailure(
    super.message, {
    super.code = 'PERMISSION_DENIED',
    super.severity = FailureSeverity.warning,
  });
}

final class PlatformChannelFailure extends Failure {
  const PlatformChannelFailure(
    super.message, {
    super.code = 'PLATFORM_CHANNEL_ERROR',
    super.severity = FailureSeverity.error,
  });
}

final class CameraFailure extends Failure {
  const CameraFailure(
    super.message, {
    super.code = 'CAMERA_ERROR',
    super.severity = FailureSeverity.error,
  });
}

final class StorageFailure extends Failure {
  const StorageFailure(
    super.message, {
    super.code = 'STORAGE_ERROR',
    super.severity = FailureSeverity.error,
  });
}

final class LockoutActiveFailure extends Failure {
  const LockoutActiveFailure(
    super.message, {
    super.code = 'LOCKOUT_ACTIVE',
    super.severity = FailureSeverity.warning,
  });
}

final class AuthFailure extends Failure {
  const AuthFailure(
    super.message, {
    super.code = 'AUTH_ERROR',
    super.severity = FailureSeverity.warning,
  });
}

final class UnknownFailure extends Failure {
  const UnknownFailure(
    super.message, {
    super.code = 'UNKNOWN_ERROR',
    super.severity = FailureSeverity.critical,
  });
}
