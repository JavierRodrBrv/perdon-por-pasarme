import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/usecases/get_permissions_status_usecase.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/usecases/open_permission_settings_usecase.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/bloc/permissions_event.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/bloc/permissions_state.dart';

export 'permissions_event.dart';
export 'permissions_state.dart';

final class PermissionsBloc extends Bloc<PermissionsEvent, PermissionsState> {
  final GetPermissionsStatusUseCase _getPermissionsStatus;
  final OpenPermissionSettingsUseCase _openPermissionSettings;

  PermissionsBloc({
    required this._getPermissionsStatus,
    required this._openPermissionSettings,
  }) : super(const PermissionsState()) {
    on<PermissionsStatusRequested>(_onStatusRequested);
    on<PermissionSettingRequested>(_onSettingRequested);
  }

  Future<void> _onStatusRequested(
    PermissionsStatusRequested event,
    Emitter<PermissionsState> emit,
  ) async {
    emit(state.copyWith(loadStatus: PermissionsLoadStatus.loading, clearError: true));
    final result = await _getPermissionsStatus(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(loadStatus: PermissionsLoadStatus.failure, errorMessage: failure.message),
      ),
      (status) => emit(
        state.copyWith(loadStatus: PermissionsLoadStatus.loaded, permissions: status),
      ),
    );
  }

  Future<void> _onSettingRequested(
    PermissionSettingRequested event,
    Emitter<PermissionsState> emit,
  ) async {
    final result = await _openPermissionSettings(event.type);
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => add(const PermissionsStatusRequested()),
    );
  }
}
