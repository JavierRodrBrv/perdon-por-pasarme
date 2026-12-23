import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';

abstract interface class ApologyRepository {
  Future<Result<List<ApologyVideoRecord>, Failure>> getRecords();

  Future<Result<ApologyVideoRecord, Failure>> saveRecord(
    ApologyVideoRecord record,
  );

  Future<Result<int, Failure>> retryPendingSync();
}
