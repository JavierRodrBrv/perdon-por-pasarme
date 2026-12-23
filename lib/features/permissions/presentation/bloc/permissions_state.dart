import 'package:equatable/equatable.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/entities/android_permissions_status.dart';

enum PermissionsLoadStatus { initial, loading, loaded, failure }

final class PermissionsState extends Equatable {
  final PermissionsLoadStatus loadStatus;
  final AndroidPermissionsStatus permissions;
  final String? errorMessage;

  const PermissionsState({
    this.loadStatus = PermissionsLoadStatus.initial,
    this.permissions = const AndroidPermissionsStatus.allDenied(),
    this.errorMessage,
  });

  PermissionsState copyWith({
    PermissionsLoadStatus? loadStatus,
    AndroidPermissionsStatus? permissions,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PermissionsState(
      loadStatus: loadStatus ?? this.loadStatus,
      permissions: permissions ?? this.permissions,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [loadStatus, permissions, errorMessage];
}
