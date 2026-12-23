import 'package:equatable/equatable.dart';
import 'package:perdon_por_pasarme/core/config/app_config.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';

enum ApologyRecorderPhase {
  idle,
  preparing,
  recording,
  saving,
  completed,
  failure,
}

final class ApologyRecorderState extends Equatable {
  final ApologyRecorderPhase phase;
  final int totalSeconds;
  final int secondsRemaining;
  final bool cameraUnavailable;
  final ApologyVideoRecord? savedRecord;
  final String? errorMessage;

  const ApologyRecorderState({
    this.phase = ApologyRecorderPhase.idle,
    this.totalSeconds = AppConfig.apologyDurationSeconds,
    this.secondsRemaining = AppConfig.apologyDurationSeconds,
    this.cameraUnavailable = false,
    this.savedRecord,
    this.errorMessage,
  });

  double get progress {
    if (totalSeconds <= 0) {
      return 1.0;
    }
    return ((totalSeconds - secondsRemaining) / totalSeconds).clamp(0.0, 1.0);
  }

  String get formattedCountdown {
    final clamped = secondsRemaining.clamp(0, 59);
    return '00:${clamped.toString().padLeft(2, '0')}';
  }

  bool get isRecording => phase == ApologyRecorderPhase.recording;

  bool get isFinished =>
      phase == ApologyRecorderPhase.completed ||
      phase == ApologyRecorderPhase.failure;

  ApologyRecorderState copyWith({
    ApologyRecorderPhase? phase,
    int? totalSeconds,
    int? secondsRemaining,
    bool? cameraUnavailable,
    ApologyVideoRecord? savedRecord,
    bool clearSavedRecord = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ApologyRecorderState(
      phase: phase ?? this.phase,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
      cameraUnavailable: cameraUnavailable ?? this.cameraUnavailable,
      savedRecord: clearSavedRecord ? null : (savedRecord ?? this.savedRecord),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    phase,
    totalSeconds,
    secondsRemaining,
    cameraUnavailable,
    savedRecord,
    errorMessage,
  ];
}
