import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/repositories/apology_repository.dart';

final class RetryApologySyncUseCase implements UseCase<int, NoParams> {
  final ApologyRepository _repository;

  const RetryApologySyncUseCase(this._repository);

  @override
  Future<Result<int, Failure>> call(NoParams params) {
    return _repository.retryPendingSync();
  }
}
