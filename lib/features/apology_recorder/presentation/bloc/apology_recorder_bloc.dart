import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:perdon_por_pasarme/core/config/app_config.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/save_apology_record_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/presentation/bloc/apology_recorder_event.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/presentation/bloc/apology_recorder_state.dart';

export 'apology_recorder_event.dart';
export 'apology_recorder_state.dart';

final class ApologyRecorderBloc
    extends Bloc<ApologyRecorderEvent, ApologyRecorderState> {
  final SaveApologyRecordUseCase _saveApologyRecord;

  ApologyRecorderBloc({
    required this._saveApologyRecord,
  }) : super(const ApologyRecorderState()) {
    on<ApologyRecorderPrepared>(_onPrepared);
    on<ApologyRecordingStarted>(_onStarted);
    on<ApologyCountdownTicked>(_onTicked);
    on<ApologyRecordSaveRequested>(_onSaveRequested);
    on<ApologyRecorderReset>(_onReset);
  }

  void _onPrepared(
    ApologyRecorderPrepared event,
    Emitter<ApologyRecorderState> emit,
  ) {
    emit(
      const ApologyRecorderState(
        phase: ApologyRecorderPhase.preparing,
      ),
    );
  }

  void _onStarted(
    ApologyRecordingStarted event,
    Emitter<ApologyRecorderState> emit,
  ) {
    emit(
      state.copyWith(
        phase: ApologyRecorderPhase.recording,
        secondsRemaining: AppConfig.apologyDurationSeconds,
        cameraUnavailable: event.cameraUnavailable,
        clearSavedRecord: true,
        clearError: true,
      ),
    );
  }

  void _onTicked(
    ApologyCountdownTicked event,
    Emitter<ApologyRecorderState> emit,
  ) {
    emit(state.copyWith(secondsRemaining: event.secondsRemaining));
  }

  Future<void> _onSaveRequested(
    ApologyRecordSaveRequested event,
    Emitter<ApologyRecorderState> emit,
  ) async {
    emit(state.copyWith(phase: ApologyRecorderPhase.saving, secondsRemaining: 0));
    final result = await _saveApologyRecord(event.record);
    result.fold(
      (failure) => emit(
        state.copyWith(phase: ApologyRecorderPhase.failure, errorMessage: failure.message),
      ),
      (saved) => emit(
        state.copyWith(phase: ApologyRecorderPhase.completed, savedRecord: saved),
      ),
    );
  }

  void _onReset(
    ApologyRecorderReset event,
    Emitter<ApologyRecorderState> emit,
  ) {
    emit(const ApologyRecorderState());
  }
}
