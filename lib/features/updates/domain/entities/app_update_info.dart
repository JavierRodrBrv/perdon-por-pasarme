import 'package:equatable/equatable.dart';

/// Immutable domain entity describing an available GitHub Releases update.
final class AppUpdateInfo extends Equatable {
  final String currentVersion;
  final String latestVersion;
  final String releaseNotes;
  final String releasePageUrl;
  final String? apkDownloadUrl;
  final int? apkSizeBytes;
  final bool isMandatory;

  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseNotes,
    required this.releasePageUrl,
    this.apkDownloadUrl,
    this.apkSizeBytes,
    this.isMandatory = false,
  });

  String get formattedApkSize {
    final bytes = apkSizeBytes;
    if (bytes == null || bytes <= 0) {
      return '';
    }
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }

  @override
  List<Object?> get props => <Object?>[
    currentVersion,
    latestVersion,
    releaseNotes,
    releasePageUrl,
    apkDownloadUrl,
    apkSizeBytes,
    isMandatory,
  ];
}
