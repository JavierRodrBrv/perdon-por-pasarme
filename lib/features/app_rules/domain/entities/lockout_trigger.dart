import 'package:equatable/equatable.dart';

final class LockoutTrigger extends Equatable {
  final String packageName;
  final String appLabel;
  final DateTime lockedUntil;
  final bool isQuotaReachedNotice;

  const LockoutTrigger({
    required this.packageName,
    required this.appLabel,
    required this.lockedUntil,
    this.isQuotaReachedNotice = false,
  });

  Duration remainingAt(DateTime now) {
    if (!now.isBefore(lockedUntil)) {
      return Duration.zero;
    }
    return lockedUntil.difference(now);
  }

  int remainingDaysCeilAt(DateTime now) {
    final remaining = remainingAt(now);
    if (remaining <= Duration.zero) {
      return 0;
    }
    return (remaining.inMicroseconds / Duration.microsecondsPerDay).ceil();
  }

  @override
  List<Object?> get props => [
    packageName,
    appLabel,
    lockedUntil,
    isQuotaReachedNotice,
  ];
}
