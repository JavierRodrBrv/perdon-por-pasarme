import 'package:equatable/equatable.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';

enum ApologyGalleryStatus { initial, loading, loaded, syncing, failure }

final class ApologyGalleryState extends Equatable {
  final ApologyGalleryStatus status;
  final List<ApologyVideoRecord> records;
  final int? lastSyncedCount;
  final String? errorMessage;

  const ApologyGalleryState({
    this.status = ApologyGalleryStatus.initial,
    this.records = const <ApologyVideoRecord>[],
    this.lastSyncedCount,
    this.errorMessage,
  });

  int get pendingCount => records.where((record) => record.needsSync).length;

  bool get hasPendingSync => pendingCount > 0;

  ApologyGalleryState copyWith({
    ApologyGalleryStatus? status,
    List<ApologyVideoRecord>? records,
    int? lastSyncedCount,
    bool clearLastSyncedCount = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ApologyGalleryState(
      status: status ?? this.status,
      records: records ?? this.records,
      lastSyncedCount: clearLastSyncedCount
          ? null
          : (lastSyncedCount ?? this.lastSyncedCount),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, records, lastSyncedCount, errorMessage];
}
