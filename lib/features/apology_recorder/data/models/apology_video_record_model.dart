import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';

final class ApologyVideoRecordModel {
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

  const ApologyVideoRecordModel({
    required this.id,
    required this.packageName,
    required this.appLabel,
    required this.localFilePath,
    this.remoteStoragePath,
    required this.durationSeconds,
    required this.daysRemainingAtAttempt,
    required this.visibility,
    required this.syncStatus,
    required this.createdAt,
  });

  bool get needsSync => syncStatus != ApologySyncStatus.synced;

  factory ApologyVideoRecordModel.fromEntity(ApologyVideoRecord entity) {
    return ApologyVideoRecordModel(
      id: entity.id.trim(),
      packageName: entity.packageName.trim(),
      appLabel: entity.appLabel.trim(),
      localFilePath: entity.localFilePath.trim(),
      remoteStoragePath: entity.remoteStoragePath?.trim(),
      durationSeconds: entity.durationSeconds,
      daysRemainingAtAttempt: entity.daysRemainingAtAttempt,
      visibility: entity.visibility,
      syncStatus: entity.syncStatus,
      createdAt: entity.createdAt,
    );
  }

  factory ApologyVideoRecordModel.fromJson(Map<String, Object?> json) {
    final rawId = json['id'];
    final id = rawId is String ? rawId.trim() : '';
    final rawPackage = json['packageName'];
    final packageName = rawPackage is String ? rawPackage.trim() : '';
    if (id.isEmpty || packageName.isEmpty) {
      throw const FormatException(
        'ApologyVideoRecordModel requires id and packageName',
      );
    }

    final rawLabel = json['appLabel'];
    final labelText = rawLabel is String ? rawLabel.trim() : '';
    final appLabel = labelText.isNotEmpty ? labelText : packageName;

    final rawLocalPath = json['localFilePath'];
    final localFilePath = rawLocalPath is String ? rawLocalPath.trim() : '';

    final rawRemotePath = json['remoteStoragePath'];
    final remoteStoragePath =
        rawRemotePath is String && rawRemotePath.trim().isNotEmpty
        ? rawRemotePath.trim()
        : null;

    final rawDuration = json['durationSeconds'];
    final durationSeconds = rawDuration is num && rawDuration.toInt() >= 1
        ? rawDuration.toInt()
        : ApologyVideoRecord.defaultDurationSeconds;

    final rawDays = json['daysRemainingAtAttempt'];
    final daysRemainingAtAttempt = rawDays is num && rawDays.toInt() >= 0
        ? rawDays.toInt()
        : 0;

    final visibility = _parseVisibility(json['visibility']);
    final syncStatus = _parseSyncStatus(json['syncStatus']);

    final rawCreatedAt = json['createdAtEpochMs'];
    final createdAt = rawCreatedAt is num && rawCreatedAt > 0
        ? DateTime.fromMillisecondsSinceEpoch(rawCreatedAt.toInt())
        : DateTime.now();

    return ApologyVideoRecordModel(
      id: id,
      packageName: packageName,
      appLabel: appLabel,
      localFilePath: localFilePath,
      remoteStoragePath: remoteStoragePath,
      durationSeconds: durationSeconds,
      daysRemainingAtAttempt: daysRemainingAtAttempt,
      visibility: visibility,
      syncStatus: syncStatus,
      createdAt: createdAt,
    );
  }

  factory ApologyVideoRecordModel.fromFirestoreMap(
    String documentId,
    Map<String, Object?> data,
  ) {
    final id = documentId.trim();
    final rawPackage = data['packageName'];
    final packageName = rawPackage is String ? rawPackage.trim() : '';
    if (id.isEmpty || packageName.isEmpty) {
      throw const FormatException(
        'Firestore apology record requires id and packageName',
      );
    }

    final rawLabel = data['appLabel'];
    final labelText = rawLabel is String ? rawLabel.trim() : '';
    final appLabel = labelText.isNotEmpty ? labelText : packageName;

    final rawLocalPath = data['localFilePath'];
    final localFilePath = rawLocalPath is String ? rawLocalPath.trim() : '';

    final rawRemotePath = data['remoteStoragePath'];
    final remoteStoragePath =
        rawRemotePath is String && rawRemotePath.trim().isNotEmpty
        ? rawRemotePath.trim()
        : null;

    final rawDuration = data['durationSeconds'];
    final durationSeconds = rawDuration is num && rawDuration.toInt() >= 1
        ? rawDuration.toInt()
        : ApologyVideoRecord.defaultDurationSeconds;

    final rawDays = data['daysRemainingAtAttempt'];
    final daysRemainingAtAttempt = rawDays is num && rawDays.toInt() >= 0
        ? rawDays.toInt()
        : 0;

    final visibility = _parseVisibility(data['visibility']);

    final rawCreated = data['createdAt'];
    final createdAt = rawCreated is Timestamp
        ? rawCreated.toDate()
        : DateTime.now();

    return ApologyVideoRecordModel(
      id: id,
      packageName: packageName,
      appLabel: appLabel,
      localFilePath: localFilePath,
      remoteStoragePath: remoteStoragePath,
      durationSeconds: durationSeconds,
      daysRemainingAtAttempt: daysRemainingAtAttempt,
      visibility: visibility,
      syncStatus: ApologySyncStatus.synced,
      createdAt: createdAt,
    );
  }

  ApologyVideoRecord toEntity() {
    return ApologyVideoRecord(
      id: id,
      packageName: packageName,
      appLabel: appLabel,
      localFilePath: localFilePath,
      remoteStoragePath: remoteStoragePath,
      durationSeconds: durationSeconds,
      daysRemainingAtAttempt: daysRemainingAtAttempt,
      visibility: visibility,
      syncStatus: syncStatus,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'packageName': packageName,
      'appLabel': appLabel,
      'localFilePath': localFilePath,
      'remoteStoragePath': remoteStoragePath,
      'durationSeconds': durationSeconds,
      'daysRemainingAtAttempt': daysRemainingAtAttempt,
      'visibility': _visibilityToWire(visibility),
      'syncStatus': syncStatus.name,
      'createdAtEpochMs': createdAt.millisecondsSinceEpoch,
    };
  }

  Map<String, Object?> toFirestoreMap({
    required String userId,
    String? remoteStoragePathOverride,
  }) {
    final safeUserId = _truncate(userId.trim(), 128);
    final safePackage = _truncate(packageName.trim(), 160);
    final trimmedLabel = appLabel.trim();
    final safeLabel = _truncate(
      trimmedLabel.isNotEmpty ? trimmedLabel : safePackage,
      80,
    );
    final safeLocalPath = _truncate(localFilePath.trim(), 400);

    final candidateRemote = remoteStoragePathOverride ?? remoteStoragePath;
    final String? safeRemotePath =
        candidateRemote != null && candidateRemote.trim().isNotEmpty
        ? _truncate(candidateRemote.trim(), 400)
        : null;

    return <String, Object?>{
      'userId': safeUserId,
      'packageName': safePackage,
      'appLabel': safeLabel,
      'localFilePath': safeLocalPath,
      'remoteStoragePath': safeRemotePath,
      'durationSeconds': durationSeconds.clamp(1, 60),
      'daysRemainingAtAttempt': daysRemainingAtAttempt.clamp(0, 365),
      'visibility': _visibilityToWire(visibility),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  ApologyVideoRecordModel copyWith({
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
    return ApologyVideoRecordModel(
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

  static String _visibilityToWire(ApologyVisibility visibility) {
    return switch (visibility) {
      ApologyVisibility.privateOnly => 'private',
      ApologyVisibility.publicFeed => 'public',
    };
  }

  static ApologyVisibility _parseVisibility(Object? raw) {
    if (raw == 'public' || raw == ApologyVisibility.publicFeed.name) {
      return ApologyVisibility.publicFeed;
    }
    return ApologyVisibility.privateOnly;
  }

  static ApologySyncStatus _parseSyncStatus(Object? raw) {
    if (raw == ApologySyncStatus.synced.name) {
      return ApologySyncStatus.synced;
    }
    if (raw == ApologySyncStatus.failed.name) {
      return ApologySyncStatus.failed;
    }
    return ApologySyncStatus.pendingSync;
  }

  static String _truncate(String value, int maxLength) {
    if (value.length <= maxLength) {
      return value;
    }
    return value.substring(0, maxLength);
  }
}
