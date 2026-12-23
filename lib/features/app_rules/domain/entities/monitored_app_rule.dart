import 'package:equatable/equatable.dart';

enum AppRuleStatus { onTrack, warning, locked }

final class MonitoredAppRule extends Equatable {
  static const int defaultDailyLimitMinutes = 30;
  static const int defaultPunishmentDays = 3;
  static const int minDailyLimitMinutes = 1;
  static const int maxDailyLimitMinutes = 240;
  static const int minPunishmentDays = 1;
  static const int maxPunishmentDays = 30;
  static const double warningThreshold = 0.8;

  final String packageName;
  final String appLabel;
  final int dailyLimitMinutes;
  final int punishmentDays;
  final int usedTodayMinutes;
  final DateTime? lockedUntil;
  final DateTime createdAt;

  const MonitoredAppRule({
    required this.packageName,
    required this.appLabel,
    this.dailyLimitMinutes = defaultDailyLimitMinutes,
    this.punishmentDays = defaultPunishmentDays,
    this.usedTodayMinutes = 0,
    this.lockedUntil,
    required this.createdAt,
  });

  bool isLockedAt(DateTime now) {
    final until = lockedUntil;
    return until != null && now.isBefore(until);
  }

  Duration remainingLockoutAt(DateTime now) {
    final until = lockedUntil;
    if (until == null || !now.isBefore(until)) {
      return Duration.zero;
    }
    return until.difference(now);
  }

  double get usageProgress {
    if (dailyLimitMinutes <= 0) {
      return 1.0;
    }
    if (usedTodayMinutes <= 0) {
      return 0.0;
    }
    final ratio = usedTodayMinutes / dailyLimitMinutes;
    return ratio > 1.0 ? 1.0 : ratio;
  }

  AppRuleStatus statusAt(DateTime now) {
    if (isLockedAt(now)) {
      return AppRuleStatus.locked;
    }
    if (usageProgress >= warningThreshold) {
      return AppRuleStatus.warning;
    }
    return AppRuleStatus.onTrack;
  }

  int remainingDaysCeilAt(DateTime now) {
    final remaining = remainingLockoutAt(now);
    if (remaining <= Duration.zero) {
      return 0;
    }
    return (remaining.inMicroseconds / Duration.microsecondsPerDay).ceil();
  }

  MonitoredAppRule copyWith({
    String? packageName,
    String? appLabel,
    int? dailyLimitMinutes,
    int? punishmentDays,
    int? usedTodayMinutes,
    DateTime? lockedUntil,
    bool clearLockedUntil = false,
    DateTime? createdAt,
  }) {
    return MonitoredAppRule(
      packageName: packageName ?? this.packageName,
      appLabel: appLabel ?? this.appLabel,
      dailyLimitMinutes: dailyLimitMinutes ?? this.dailyLimitMinutes,
      punishmentDays: punishmentDays ?? this.punishmentDays,
      usedTodayMinutes: usedTodayMinutes ?? this.usedTodayMinutes,
      lockedUntil: clearLockedUntil ? null : (lockedUntil ?? this.lockedUntil),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    packageName,
    appLabel,
    dailyLimitMinutes,
    punishmentDays,
    usedTodayMinutes,
    lockedUntil,
    createdAt,
  ];
}
