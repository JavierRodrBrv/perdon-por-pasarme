import 'package:equatable/equatable.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';

sealed class Result<S, F extends Failure> extends Equatable {
  const Result();

  bool get isSuccess => this is Success<S, F>;

  bool get isErr => this is Err<S, F>;

  S? get valueOrNull => switch (this) {
    Success<S, F>(:final value) => value,
    Err<S, F>() => null,
  };

  F? get failureOrNull => switch (this) {
    Success<S, F>() => null,
    Err<S, F>(:final failure) => failure,
  };

  T fold<T>(
    T Function(F failure) onFailure,
    T Function(S value) onSuccess,
  ) {
    return switch (this) {
      Success<S, F>(:final value) => onSuccess(value),
      Err<S, F>(:final failure) => onFailure(failure),
    };
  }

  Result<R, F> map<R>(R Function(S value) transform) {
    return switch (this) {
      Success<S, F>(:final value) => Success<R, F>(transform(value)),
      Err<S, F>(:final failure) => Err<R, F>(failure),
    };
  }
}

final class Success<S, F extends Failure> extends Result<S, F> {
  final S value;

  const Success(this.value);

  @override
  List<Object?> get props => [value];
}

final class Err<S, F extends Failure> extends Result<S, F> {
  final F failure;

  const Err(this.failure);

  @override
  List<Object?> get props => [failure];
}
