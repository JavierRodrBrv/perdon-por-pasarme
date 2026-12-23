import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/repositories/apology_repository.dart';

final class SaveApologyRecordUseCase
    implements UseCase<ApologyVideoRecord, ApologyVideoRecord> {
  final ApologyRepository _repository;

  const SaveApologyRecordUseCase(this._repository);

  @override
  Future<Result<ApologyVideoRecord, Failure>> call(
    ApologyVideoRecord params,
  ) async {
    final failure = _validateRecord(params);
    if (failure != null) {
      return Err<ApologyVideoRecord, Failure>(failure);
    }
    return _repository.saveRecord(params);
  }

  ValidationFailure? _validateRecord(ApologyVideoRecord record) {
    if (record.id.trim().isEmpty || record.packageName.trim().isEmpty) {
      return const ValidationFailure('Apology record metadata is incomplete');
    }
    if (record.localFilePath.trim().isEmpty) {
      return const ValidationFailure('Apology local file path is required');
    }
    if (record.durationSeconds < 1) {
      return const ValidationFailure(
        'Apology video duration must be at least 1 second',
      );
    }
    return null;
  }
}
