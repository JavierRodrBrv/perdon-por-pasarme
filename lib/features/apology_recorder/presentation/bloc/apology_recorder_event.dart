import 'package:equatable/equatable.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';

sealed class ApologyRecorderEvent extends Equatable {
  const ApologyRecorderEvent();

  @override
  List<Object?> get props => const [];
}

final class ApologyRecorderPrepared extends ApologyRecorderEvent {
  const ApologyRecorderPrepared();
}

final class ApologyRecordingStarted extends ApologyRecorderEvent {
  final bool cameraUnavailable;

  const ApologyRecordingStarted({this.cameraUnavailable = false});

  @override
  List<Object?> get props => [cameraUnavailable];
}

final class ApologyCountdownTicked extends ApologyRecorderEvent {
  final int secondsRemaining;

  const ApologyCountdownTicked(this.secondsRemaining);

  @override
  List<Object?> get props => [secondsRemaining];
}

final class ApologyRecordSaveRequested extends ApologyRecorderEvent {
  final ApologyVideoRecord record;

  const ApologyRecordSaveRequested(this.record);

  @override
  List<Object?> get props => [record];
}

final class ApologyRecorderReset extends ApologyRecorderEvent {
  const ApologyRecorderReset();
}
