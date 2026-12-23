import 'package:equatable/equatable.dart';

enum ApologyVisibility { privateOnly, publicFeed }

enum ApologySyncStatus { pendingSync, synced, failed }

final class ApologyVideoRecord extends Equatable {
  static const int defaultDurationSeconds = 10;

  final String id;
  final String packageName;
  final String appLabel;
  final String localFilePath;
  final String? remoteStoragePath;
  final int durationSeconds;
  final int daysRemainingAtAttempt;
  final ApologyVisibility visibility;
  final ApologySyncStatus syncStatus;
  final DateTime createdAt;

  const ApologyVideoRecord({
    required this.id,
    required this.packageName,
    required this.appLabel,
    required this.localFilePath,
    this.remoteStoragePath,
    this.durationSeconds = defaultDurationSeconds,
    required this.daysRemainingAtAttempt,
    this.visibility = ApologyVisibility.privateOnly,
    this.syncStatus = ApologySyncStatus.pendingSync,
    required this.createdAt,
  });

  bool get isSynced => syncStatus == ApologySyncStatus.synced;

  bool get needsSync => syncStatus != ApologySyncStatus.synced;

  ApologyVideoRecord copyWith({
    String? id,
    String? packageName,
    String? appLabel,
    String? localFilePath,
    String? remoteStoragePath,
    bool clearRemoteStoragePath = false,
    int? durationSeconds,
    int? daysRemainingAtAttempt,
    ApologyVisibility? visibility,
    ApologySyncStatus? syncStatus,
    DateTime? createdAt,
  }) {
    return ApologyVideoRecord(
      id: id ?? this.id,
      packageName: packageName ?? this.packageName,
      appLabel: appLabel ?? this.appLabel,
      localFilePath: localFilePath ?? this.localFilePath,
      remoteStoragePath: clearRemoteStoragePath
          ? null
          : (remoteStoragePath ?? this.remoteStoragePath),
      durationSeconds: durationSeconds ?? this.durationSeconds,
      daysRemainingAtAttempt:
          daysRemainingAtAttempt ?? this.daysRemainingAtAttempt,
      visibility: visibility ?? this.visibility,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    packageName,
    appLabel,
    localFilePath,
    remoteStoragePath,
    durationSeconds,
    daysRemainingAtAttempt,
    visibility,
    syncStatus,
    createdAt,
  ];
}
