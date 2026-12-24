import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/features/updates/domain/entities/app_update_info.dart';

abstract interface class AppUpdateRepository {
  Future<Result<AppUpdateInfo?, Failure>> checkForUpdate({
    bool ignoreDismissed = false,
  });

  Future<Result<String, Failure>> downloadUpdateApk({
    required String downloadUrl,
    required void Function(double progress, int receivedBytes, int totalBytes)
    onProgress,
  });

  Future<Result<bool, Failure>> installDownloadedApk(String filePath);

  Future<bool> openReleasePage(String url);

  Future<void> dismissVersion(String version);
}
