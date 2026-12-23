import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/apology_gallery/presentation/bloc/apology_gallery_event.dart';
import 'package:perdon_por_pasarme/features/apology_gallery/presentation/bloc/apology_gallery_state.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/get_apology_records_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/retry_apology_sync_usecase.dart';

export 'apology_gallery_event.dart';
export 'apology_gallery_state.dart';

final class ApologyGalleryBloc
    extends Bloc<ApologyGalleryEvent, ApologyGalleryState> {
  final GetApologyRecordsUseCase _getApologyRecords;
  final RetryApologySyncUseCase _retryApologySync;

  ApologyGalleryBloc({
    required this._getApologyRecords,
    required this._retryApologySync,
  }) : super(const ApologyGalleryState()) {
    on<ApologyGalleryLoaded>(_onLoaded);
    on<ApologyGallerySyncRetried>(_onSyncRetried);
    on<ApologyGalleryFeedbackCleared>(_onFeedbackCleared);
  }

  Future<void> _onLoaded(
    ApologyGalleryLoaded event,
    Emitter<ApologyGalleryState> emit,
  ) async {
    emit(state.copyWith(status: ApologyGalleryStatus.loading, clearError: true));
    final result = await _getApologyRecords(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(status: ApologyGalleryStatus.failure, errorMessage: failure.message),
      ),
      (records) => emit(
        state.copyWith(status: ApologyGalleryStatus.loaded, records: records),
      ),
    );
  }

  Future<void> _onSyncRetried(
    ApologyGallerySyncRetried event,
    Emitter<ApologyGalleryState> emit,
  ) async {
    emit(state.copyWith(status: ApologyGalleryStatus.syncing, clearError: true));
    final result = await _retryApologySync(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(status: ApologyGalleryStatus.loaded, errorMessage: failure.message),
      ),
      (syncedCount) {
        emit(state.copyWith(status: ApologyGalleryStatus.loaded, lastSyncedCount: syncedCount));
        add(const ApologyGalleryLoaded());
      },
    );
  }

  void _onFeedbackCleared(
    ApologyGalleryFeedbackCleared event,
    Emitter<ApologyGalleryState> emit,
  ) {
    emit(state.copyWith(clearLastSyncedCount: true, clearError: true));
  }
}
