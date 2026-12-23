import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/error_mappers.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/data/datasources/apology_firebase_data_source.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/data/datasources/apology_local_data_source.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/data/models/apology_video_record_model.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/repositories/apology_repository.dart';

final class ApologyRepositoryImpl implements ApologyRepository {
  final ApologyLocalDataSource _localDataSource;
  final ApologyFirebaseDataSource _firebaseDataSource;

  const ApologyRepositoryImpl({
    required this._localDataSource,
    required this._firebaseDataSource,
  });

  @override
  Future<Result<List<ApologyVideoRecord>, Failure>> getRecords() async {
    try {
      final models = await _localDataSource.getRecords();
      return Success<List<ApologyVideoRecord>, Failure>(
        models.map((model) => model.toEntity()).toList(growable: false),
      );
    } catch (error) {
      return Err<List<ApologyVideoRecord>, Failure>(
        ErrorMapper.mapException(error),
      );
    }
  }

  @override
  Future<Result<ApologyVideoRecord, Failure>> saveRecord(
    ApologyVideoRecord record,
  ) async {
    try {
      final pendingModel = ApologyVideoRecordModel.fromEntity(
        record.copyWith(syncStatus: ApologySyncStatus.pendingSync),
      );
      final savedLocal = await _localDataSource.upsertRecord(pendingModel);

      if (_firebaseDataSource.isAvailable) {
        try {
          final uploaded = await _firebaseDataSource.uploadRecord(savedLocal);
          final syncedLocal = await _localDataSource.upsertRecord(uploaded);
          return Success<ApologyVideoRecord, Failure>(syncedLocal.toEntity());
        } catch (_) {
          // Preserve local pendingSync record so the apology is never lost.
        }
      }

      return Success<ApologyVideoRecord, Failure>(savedLocal.toEntity());
    } catch (error) {
      return Err<ApologyVideoRecord, Failure>(ErrorMapper.mapException(error));
    }
  }

  @override
  Future<Result<int, Failure>> retryPendingSync() async {
    try {
      if (!_firebaseDataSource.isAvailable) {
        return const Success<int, Failure>(0);
      }

      final records = await _localDataSource.getRecords();
      var syncedCount = 0;

      for (final record in records) {
        if (!record.needsSync) {
          continue;
        }
        try {
          final uploaded = await _firebaseDataSource.uploadRecord(record);
          await _localDataSource.upsertRecord(uploaded);
          syncedCount++;
        } catch (_) {
          // Leave pending and continue retrying the remaining queue.
        }
      }

      return Success<int, Failure>(syncedCount);
    } catch (error) {
      return Err<int, Failure>(ErrorMapper.mapException(error));
    }
  }
}
