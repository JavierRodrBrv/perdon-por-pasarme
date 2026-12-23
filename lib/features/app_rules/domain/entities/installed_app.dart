import 'package:equatable/equatable.dart';

final class InstalledApp extends Equatable {
  final String packageName;
  final String appLabel;
  final bool isSystemApp;

  const InstalledApp({
    required this.packageName,
    required this.appLabel,
    this.isSystemApp = false,
  });

  @override
  List<Object?> get props => [packageName, appLabel, isSystemApp];
}
