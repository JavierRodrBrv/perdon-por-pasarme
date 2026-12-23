import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/monitored_app_rule.dart';

final class MonitoredAppRuleModel {
  final String packageName;
  final String appLabel;
  final int dailyLimitMinutes;
  final int punishmentDays;
  final int usedTodayMinutes;
  final DateTime? lockedUntil;
  final DateTime createdAt;

  const MonitoredAppRuleModel({
    required this.packageName,
    required this.appLabel,
    required this.dailyLimitMinutes,
    required this.punishmentDays,
    required this.usedTodayMinutes,
    this.lockedUntil,
    required this.createdAt,
  });

  factory MonitoredAppRuleModel.fromEntity(MonitoredAppRule entity) {
    return MonitoredAppRuleModel(
      packageName: entity.packageName.trim(),
      appLabel: entity.appLabel.trim(),
      dailyLimitMinutes: entity.dailyLimitMinutes,
      punishmentDays: entity.punishmentDays,
      usedTodayMinutes: entity.usedTodayMinutes,
      lockedUntil: entity.lockedUntil,
      createdAt: entity.createdAt,
    );
  }

  factory MonitoredAppRuleModel.fromJson(Map<String, Object?> json) {
    final rawPackage = json['packageName'];
    final packageName = rawPackage is String ? rawPackage.trim() : '';
    if (packageName.isEmpty) {
      throw const FormatException('MonitoredAppRuleModel requires packageName');
    }

    final rawLabel = json['appLabel'];
    final labelText = rawLabel is String ? rawLabel.trim() : '';
    final appLabel = labelText.isNotEmpty ? labelText : packageName;

    final dailyLimitMinutes = _parseInt(
      json['dailyLimitMinutes'],
      fallback: MonitoredAppRule.defaultDailyLimitMinutes,
      min: MonitoredAppRule.minDailyLimitMinutes,
    );
    final punishmentDays = _parseInt(
      json['punishmentDays'],
      fallback: MonitoredAppRule.defaultPunishmentDays,
      min: MonitoredAppRule.minPunishmentDays,
    );
    final usedTodayMinutes = _parseInt(
      json['usedTodayMinutes'],
      fallback: 0,
      min: 0,
    );

    final rawLockedUntil = json['lockedUntilEpochMs'];
    final DateTime? lockedUntil = rawLockedUntil is num && rawLockedUntil > 0
        ? DateTime.fromMillisecondsSinceEpoch(rawLockedUntil.toInt())
        : null;

    final rawCreatedAt = json['createdAtEpochMs'];
    final DateTime createdAt = rawCreatedAt is num && rawCreatedAt > 0
        ? DateTime.fromMillisecondsSinceEpoch(rawCreatedAt.toInt())
        : DateTime.now();

    return MonitoredAppRuleModel(
      packageName: packageName,
      appLabel: appLabel,
      dailyLimitMinutes: dailyLimitMinutes,
      punishmentDays: punishmentDays,
      usedTodayMinutes: usedTodayMinutes,
      lockedUntil: lockedUntil,
      createdAt: createdAt,
    );
  }

  factory MonitoredAppRuleModel.fromFirestoreMap(
    String documentId,
    Map<String, Object?> data,
  ) {
    final rawPackage = data['packageName'];
    final packageName = rawPackage is String && rawPackage.trim().isNotEmpty
        ? rawPackage.trim()
        : documentId.trim();
    if (packageName.isEmpty) {
      throw const FormatException('Firestore rule missing packageName');
    }

    final rawLabel = data['appLabel'];
    final labelText = rawLabel is String ? rawLabel.trim() : '';
    final appLabel = labelText.isNotEmpty ? labelText : packageName;

    final dailyLimitMinutes = _parseInt(
      data['dailyLimitMinutes'],
      fallback: MonitoredAppRule.defaultDailyLimitMinutes,
      min: MonitoredAppRule.minDailyLimitMinutes,
    );
    final punishmentDays = _parseInt(
      data['punishmentDays'],
      fallback: MonitoredAppRule.defaultPunishmentDays,
      min: MonitoredAppRule.minPunishmentDays,
    );
    final usedTodayMinutes = _parseInt(
      data['usedTodayMinutes'],
      fallback: 0,
      min: 0,
    );

    final rawLocked = data['lockedUntil'];
    final DateTime? lockedUntil = rawLocked is Timestamp
        ? rawLocked.toDate()
        : null;

    final rawUpdated = data['updatedAt'];
    final DateTime createdAt = rawUpdated is Timestamp
        ? rawUpdated.toDate()
        : DateTime.now();

    return MonitoredAppRuleModel(
      packageName: packageName,
      appLabel: appLabel,
      dailyLimitMinutes: dailyLimitMinutes,
      punishmentDays: punishmentDays,
      usedTodayMinutes: usedTodayMinutes,
      lockedUntil: lockedUntil,
      createdAt: createdAt,
    );
  }

  MonitoredAppRule toEntity() {
    return MonitoredAppRule(
      packageName: packageName,
      appLabel: appLabel,
      dailyLimitMinutes: dailyLimitMinutes,
      punishmentDays: punishmentDays,
      usedTodayMinutes: usedTodayMinutes,
      lockedUntil: lockedUntil,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'packageName': packageName,
      'appLabel': appLabel,
      'dailyLimitMinutes': dailyLimitMinutes,
      'punishmentDays': punishmentDays,
      'usedTodayMinutes': usedTodayMinutes,
      'lockedUntilEpochMs': lockedUntil?.millisecondsSinceEpoch,
      'createdAtEpochMs': createdAt.millisecondsSinceEpoch,
    };
  }

  Map<String, Object?> toNativeMap() {
    return <String, Object?>{
      'packageName': packageName,
      'appLabel': appLabel,
      'dailyLimitMinutes': dailyLimitMinutes,
      'punishmentDays': punishmentDays,
      'lockedUntilEpochMs': lockedUntil?.millisecondsSinceEpoch,
    };
  }

  Map<String, Object?> toFirestoreMap() {
    final safePackage = _truncate(packageName.trim(), 160);
    final trimmedLabel = appLabel.trim();
    final safeLabel = _truncate(
      trimmedLabel.isNotEmpty ? trimmedLabel : safePackage,
      80,
    );

    return <String, Object?>{
      'packageName': safePackage,
      'appLabel': safeLabel,
      'dailyLimitMinutes': dailyLimitMinutes.clamp(1, 1440),
      'punishmentDays': punishmentDays.clamp(1, 365),
      'usedTodayMinutes': usedTodayMinutes.clamp(0, 1440),
      'lockedUntil':
          lockedUntil != null ? Timestamp.fromDate(lockedUntil!) : null,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  MonitoredAppRuleModel copyWith({
    String? packageName,
    String? appLabel,
    int? dailyLimitMinutes,
    int? punishmentDays,
    int? usedTodayMinutes,
    DateTime? lockedUntil,
    bool clearLockedUntil = false,
    DateTime? createdAt,
  }) {
    return MonitoredAppRuleModel(
      packageName: packageName ?? this.packageName,
      appLabel: appLabel ?? this.appLabel,
      dailyLimitMinutes: dailyLimitMinutes ?? this.dailyLimitMinutes,
      punishmentDays: punishmentDays ?? this.punishmentDays,
      usedTodayMinutes: usedTodayMinutes ?? this.usedTodayMinutes,
      lockedUntil: clearLockedUntil ? null : (lockedUntil ?? this.lockedUntil),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static int _parseInt(
    Object? value, {
    required int fallback,
    required int min,
  }) {
    final parsed = value is num ? value.toInt() : fallback;
    return parsed < min ? min : parsed;
  }

  static String _truncate(String value, int maxLength) {
    if (value.length <= maxLength) {
      return value;
    }
    return value.substring(0, maxLength);
  }
}
