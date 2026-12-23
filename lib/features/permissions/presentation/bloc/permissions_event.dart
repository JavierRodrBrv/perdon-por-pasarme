import 'package:equatable/equatable.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/entities/android_permissions_status.dart';

sealed class PermissionsEvent extends Equatable {
  const PermissionsEvent();

  @override
  List<Object?> get props => const [];
}

final class PermissionsStatusRequested extends PermissionsEvent {
  const PermissionsStatusRequested();
}

final class PermissionSettingRequested extends PermissionsEvent {
  final AndroidPermissionType type;

  const PermissionSettingRequested(this.type);

  @override
  List<Object?> get props => [type];
}
