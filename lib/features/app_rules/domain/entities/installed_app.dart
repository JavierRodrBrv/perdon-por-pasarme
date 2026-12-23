import 'dart:typed_data';

import 'package:equatable/equatable.dart';

final class InstalledApp extends Equatable {
  final String packageName;
  final String appLabel;
  final bool isSystemApp;
  final Uint8List? iconBytes;

  const InstalledApp({
    required this.packageName,
    required this.appLabel,
    this.isSystemApp = false,
    this.iconBytes,
  });

  @override
  List<Object?> get props => [packageName, appLabel, isSystemApp, iconBytes];
}
