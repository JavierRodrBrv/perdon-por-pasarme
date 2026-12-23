import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/repositories/apology_repository.dart';

final class GetApologyRecordsUseCase
    implements UseCase<List<ApologyVideoRecord>, NoParams> {
  final ApologyRepository _repository;

  const GetApologyRecordsUseCase(this._repository);

  @override
  Future<Result<List<ApologyVideoRecord>, Failure>> call(NoParams params) {
    return _repository.getRecords();
  }
}
