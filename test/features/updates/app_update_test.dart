import 'package:flutter_test/flutter_test.dart';
import 'package:perdon_por_pasarme/features/updates/data/repositories/github_app_update_repository.dart';
import 'package:perdon_por_pasarme/features/updates/domain/usecases/compare_semver_usecase.dart';

void main() {
  group('CompareSemVerUseCase', () {
    const semVer = CompareSemVerUseCase();

    test('compares semantic versions ignoring leading v and build metadata', () {
      expect(semVer.isNewer(current: '1.0.0', latest: '1.0.1'), isTrue);
      expect(semVer.isNewer(current: '1.0.0', latest: 'v1.1.0+2'), isTrue);
      expect(semVer.isNewer(current: '1.2.0', latest: '1.2.0'), isFalse);
      expect(semVer.isNewer(current: '1.2.0', latest: '1.1.9'), isFalse);
    });
  });

  group('GithubAppUpdateRepository.parseReleaseJson', () {
    test('returns AppUpdateInfo when release is newer and extracts APK asset', () {
      final info = GithubAppUpdateRepository.parseReleaseJson(
        <String, dynamic>{
          'tag_name': 'v1.1.0',
          'body': '## Novedades\n- Mejora 1\n[FORCE]',
          'html_url':
              'https://github.com/JavierRodrBrv/perdon-por-pasarme/releases/tag/v1.1.0',
          'assets': <dynamic>[
            <String, dynamic>{
              'name': 'PerdonPorPasarme-v1.1.0.apk',
              'browser_download_url':
                  'https://github.com/JavierRodrBrv/perdon-por-pasarme/releases/download/v1.1.0/PerdonPorPasarme-v1.1.0.apk',
              'size': 58 * 1024 * 1024,
            },
          ],
        },
        currentVersion: '1.0.0',
      );

      expect(info, isNotNull);
      expect(info!.latestVersion, '1.1.0');
      expect(info.isMandatory, isTrue);
      expect(info.apkDownloadUrl, endsWith('.apk'));
      expect(info.formattedApkSize, '58.0 MB');
      expect(info.releaseNotes, contains('• Mejora 1'));
      expect(info.releaseNotes, isNot(contains('[FORCE]')));
    });

    test('returns null when release version is same or older', () {
      final info = GithubAppUpdateRepository.parseReleaseJson(
        <String, dynamic>{
          'tag_name': 'v1.0.0',
          'body': 'Initial release',
          'html_url': 'https://example.com',
        },
        currentVersion: '1.0.0',
      );

      expect(info, isNull);
    });
  });
}
