import 'dart:typed_data';

import 'package:perdon_por_pasarme/features/app_rules/domain/entities/installed_app.dart';

final class InstalledAppModel {
  final String packageName;
  final String appLabel;
  final bool isSystemApp;
  final Uint8List? iconBytes;

  const InstalledAppModel({
    required this.packageName,
    required this.appLabel,
    this.isSystemApp = false,
    this.iconBytes,
  });

  factory InstalledAppModel.fromEntity(InstalledApp entity) {
    return InstalledAppModel(
      packageName: entity.packageName,
      appLabel: entity.appLabel,
      isSystemApp: entity.isSystemApp,
      iconBytes: entity.iconBytes,
    );
  }

  factory InstalledAppModel.fromPlatformMap(Map<Object?, Object?> map) {
    final rawPackage = map['packageName'];
    final packageName = rawPackage is String ? rawPackage.trim() : '';
    if (packageName.isEmpty) {
      throw const FormatException('InstalledAppModel requires packageName');
    }

    final rawLabel = map['appLabel'];
    final trimmedLabel = rawLabel is String ? rawLabel.trim() : '';
    final appLabel = trimmedLabel.isNotEmpty ? trimmedLabel : packageName;

    final rawSystem = map['isSystemApp'];
    final isSystemApp = rawSystem is bool && rawSystem;

    final rawIcon = map['iconBytes'];
    final iconBytes = rawIcon is Uint8List && rawIcon.isNotEmpty
        ? rawIcon
        : null;

    return InstalledAppModel(
      packageName: packageName,
      appLabel: appLabel,
      isSystemApp: isSystemApp,
      iconBytes: iconBytes,
    );
  }

  InstalledApp toEntity() {
    return InstalledApp(
      packageName: packageName,
      appLabel: appLabel,
      isSystemApp: isSystemApp,
      iconBytes: iconBytes,
    );
  }
}
