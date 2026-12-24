import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/features/updates/domain/entities/app_update_info.dart';
import 'package:perdon_por_pasarme/features/updates/domain/repositories/app_update_repository.dart';
import 'package:perdon_por_pasarme/features/updates/domain/usecases/compare_semver_usecase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// GitHub Releases backed implementation of [AppUpdateRepository].
final class GithubAppUpdateRepository implements AppUpdateRepository {
  static const String _userAgent = 'PerdonPorPasarmeApp';
  static const String _githubAcceptHeader = 'application/vnd.github+json';
  static const String _forceMarker = '[FORCE]';
  static const String _apkFileName = 'perdon_update.apk';
  static const Duration _checkTimeout = Duration(seconds: 6);
  static const Duration _downloadConnectionTimeout = Duration(seconds: 15);
  static const String _dismissedVersionKey =
      'perdon_dismissed_update_version_v1';
  static const String _dismissedAtKey = 'perdon_dismissed_update_at_v1';
  static const MethodChannel _defaultChannel = MethodChannel(
    'com.perdonporpasarme/blocker',
  );

  final String owner;
  final String repo;
  final CompareSemVerUseCase _semVer;
  final HttpClient? _injectedHttpClient;
  final Future<String> Function()? _currentVersionProvider;
  final DateTime Function() _nowProvider;
  final Duration _cooldown;
  final MethodChannel _channel;
  final SharedPreferences? _prefs;

  GithubAppUpdateRepository({
    this.owner = 'JavierRodrBrv',
    this.repo = 'perdon-por-pasarme',
    CompareSemVerUseCase? semVer,
    HttpClient? httpClient,
    this._currentVersionProvider,
    DateTime Function()? nowProvider,
    this._cooldown = const Duration(hours: 24),
    MethodChannel? channel,
    SharedPreferences? sharedPreferences,
  }) : _semVer = semVer ?? const CompareSemVerUseCase(),
       _injectedHttpClient = httpClient,
       _nowProvider = nowProvider ?? DateTime.now,
       _channel = channel ?? _defaultChannel,
       _prefs = sharedPreferences;

  Future<String> _resolveCurrentVersion() async {
    final provider = _currentVersionProvider;
    if (provider != null) {
      return provider();
    }
    try {
      final raw = await _channel.invokeMethod<String>('getAppVersion');
      final trimmed = raw?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        return trimmed;
      }
    } catch (_) {
      // Fallback safely when channel is unavailable in tests.
    }
    return '1.0.0';
  }

  @visibleForTesting
  static AppUpdateInfo? parseReleaseJson(
    Map<String, dynamic> json, {
    required String currentVersion,
    CompareSemVerUseCase? semVer,
  }) {
    final rawTag = (json['tag_name'] as String?)?.trim() ?? '';
    if (rawTag.isEmpty) {
      return null;
    }

    final latestVersion = _stripLeadingV(rawTag);
    if (latestVersion.isEmpty) {
      return null;
    }

    final comparator = semVer ?? const CompareSemVerUseCase();
    if (!comparator.isNewer(current: currentVersion, latest: latestVersion)) {
      return null;
    }

    final rawBody = (json['body'] as String?) ?? '';
    final isMandatory = rawBody.contains(_forceMarker);
    final releaseNotes = _sanitizeReleaseNotes(rawBody);
    final releasePageUrl = (json['html_url'] as String?)?.trim() ?? '';

    String? apkDownloadUrl;
    int? apkSizeBytes;
    final rawAssets = json['assets'];
    if (rawAssets is List<dynamic>) {
      for (final item in rawAssets) {
        if (item is Map<String, dynamic>) {
          final name = (item['name'] as String?)?.trim() ?? '';
          if (name.toLowerCase().endsWith('.apk')) {
            final url = (item['browser_download_url'] as String?)?.trim() ?? '';
            if (url.isNotEmpty) {
              apkDownloadUrl = url;
              apkSizeBytes = (item['size'] as num?)?.toInt();
              break;
            }
          }
        }
      }
    }

    return AppUpdateInfo(
      currentVersion: currentVersion,
      latestVersion: latestVersion,
      releaseNotes: releaseNotes,
      releasePageUrl: releasePageUrl,
      apkDownloadUrl: apkDownloadUrl,
      apkSizeBytes: apkSizeBytes,
      isMandatory: isMandatory,
    );
  }

  static String _stripLeadingV(String version) {
    if (version.startsWith('v') || version.startsWith('V')) {
      return version.substring(1).trim();
    }
    return version;
  }

  static String _sanitizeReleaseNotes(String raw) {
    final withoutForce = raw.replaceAll(_forceMarker, '');
    final lines = withoutForce.split(RegExp(r'\r?\n'));
    final cleaned = <String>[];

    for (final rawLine in lines) {
      var line = rawLine.trim();
      if (line.isEmpty) {
        continue;
      }
      final lower = line.toLowerCase();
      if (lower.contains('full changelog') ||
          lower.startsWith("## what's changed") ||
          lower.startsWith('## new contributors')) {
        continue;
      }
      line = line.replaceFirst(RegExp(r'^#{1,6}\s+'), '');
      if (line.startsWith('- ') || line.startsWith('* ')) {
        line = '• ${line.substring(2).trim()}';
      }
      line = line
          .replaceAll('**', '')
          .replaceAll('__', '')
          .replaceAll('`', '')
          .trim();
      if (line.isNotEmpty) {
        cleaned.add(line);
      }
    }

    return cleaned.join('\n');
  }

  @override
  Future<Result<AppUpdateInfo?, Failure>> checkForUpdate({
    bool ignoreDismissed = false,
  }) async {
    if (kIsWeb) {
      return const Success<AppUpdateInfo?, Failure>(null);
    }

    final client = _injectedHttpClient ?? HttpClient();
    final ownsClient = _injectedHttpClient == null;
    if (ownsClient) {
      client.connectionTimeout = _checkTimeout;
    }

    try {
      final uri = Uri.https(
        'api.github.com',
        '/repos/$owner/$repo/releases/latest',
      );
      final request = await client.getUrl(uri).timeout(_checkTimeout);
      request.headers.set(HttpHeaders.acceptHeader, _githubAcceptHeader);
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);

      final response = await request.close().timeout(_checkTimeout);
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(_checkTimeout);

      if (response.statusCode == HttpStatus.notFound) {
        return const Success<AppUpdateInfo?, Failure>(null);
      }

      if (response.statusCode != HttpStatus.ok) {
        return Err<AppUpdateInfo?, Failure>(
          ServerFailure('GitHub Releases HTTP ${response.statusCode}'),
        );
      }

      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        return const Err<AppUpdateInfo?, Failure>(
          ServerFailure('Invalid release response format'),
        );
      }

      final currentVersion = await _resolveCurrentVersion();
      final info = parseReleaseJson(
        decoded,
        currentVersion: currentVersion,
        semVer: _semVer,
      );

      if (info == null) {
        return const Success<AppUpdateInfo?, Failure>(null);
      }

      if (!ignoreDismissed && !info.isMandatory) {
        final dismissed = await _isDismissedWithinCooldown(info.latestVersion);
        if (dismissed) {
          return const Success<AppUpdateInfo?, Failure>(null);
        }
      }

      return Success<AppUpdateInfo?, Failure>(info);
    } on TimeoutException {
      return const Err<AppUpdateInfo?, Failure>(
        NetworkFailure('Timeout checking for updates'),
      );
    } on SocketException catch (error) {
      return Err<AppUpdateInfo?, Failure>(
        NetworkFailure('Offline while checking updates: ${error.message}'),
      );
    } catch (error) {
      return Err<AppUpdateInfo?, Failure>(
        ServerFailure('Could not check for updates: $error'),
      );
    } finally {
      if (ownsClient) {
        client.close();
      }
    }
  }

  @override
  Future<Result<String, Failure>> downloadUpdateApk({
    required String downloadUrl,
    required void Function(double progress, int receivedBytes, int totalBytes)
    onProgress,
  }) async {
    if (kIsWeb) {
      return const Err<String, Failure>(
        ServerFailure('APK download is not supported on web'),
      );
    }

    final uri = Uri.tryParse(downloadUrl);
    if (uri == null || !uri.hasScheme) {
      return const Err<String, Failure>(
        ValidationFailure('Invalid APK download URL'),
      );
    }

    final client = _injectedHttpClient ?? HttpClient();
    final ownsClient = _injectedHttpClient == null;
    if (ownsClient) {
      client.connectionTimeout = _downloadConnectionTimeout;
    }

    IOSink? sink;
    var sinkClosed = false;

    try {
      final request = await client
          .getUrl(uri)
          .timeout(_downloadConnectionTimeout);
      request.followRedirects = true;
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);

      final response = await request.close().timeout(
        _downloadConnectionTimeout,
      );

      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        return Err<String, Failure>(
          ServerFailure('Failed to download APK (HTTP ${response.statusCode})'),
        );
      }

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$_apkFileName');
      sink = file.openWrite(mode: FileMode.writeOnly);

      final totalBytes = response.contentLength;
      var receivedBytes = 0;

      await for (final chunk in response) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        final progress = totalBytes > 0
            ? (receivedBytes / totalBytes).clamp(0.0, 1.0)
            : -1.0;
        onProgress(progress, receivedBytes, totalBytes);
      }

      await sink.flush();
      await sink.close();
      sinkClosed = true;

      return Success<String, Failure>(file.path);
    } on TimeoutException {
      return const Err<String, Failure>(
        NetworkFailure('Timeout downloading update APK'),
      );
    } on SocketException catch (error) {
      return Err<String, Failure>(
        NetworkFailure('Connection lost downloading APK: ${error.message}'),
      );
    } catch (error) {
      return Err<String, Failure>(
        ServerFailure('Failed to download update APK: $error'),
      );
    } finally {
      if (sink != null && !sinkClosed) {
        try {
          await sink.close();
        } catch (_) {
          // Ignore cleanup errors.
        }
      }
      if (ownsClient) {
        client.close();
      }
    }
  }

  @override
  Future<Result<bool, Failure>> installDownloadedApk(String filePath) async {
    try {
      final launched = await _channel.invokeMethod<bool>(
        'installApk',
        <String, Object?>{'filePath': filePath},
      );
      return Success<bool, Failure>(launched == true);
    } on MissingPluginException catch (error) {
      return Err<bool, Failure>(
        PlatformChannelFailure(
          error.message ?? 'Native APK installer unavailable',
        ),
      );
    } on PlatformException catch (error) {
      return Err<bool, Failure>(
        PlatformChannelFailure(error.message ?? error.code),
      );
    } catch (error) {
      return Err<bool, Failure>(
        PlatformChannelFailure('Failed to launch APK installer: $error'),
      );
    }
  }

  @override
  Future<bool> openReleasePage(String url) async {
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openExternalUrl',
        <String, Object?>{'url': url},
      );
      return opened == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> dismissVersion(String version) async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      await prefs.setString(_dismissedVersionKey, version);
      await prefs.setInt(
        _dismissedAtKey,
        _nowProvider().millisecondsSinceEpoch,
      );
    } catch (_) {
      // Non-fatal persistence failure.
    }
  }

  Future<bool> _isDismissedWithinCooldown(String version) async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      final dismissedVersion = prefs.getString(_dismissedVersionKey);
      final dismissedAtMs = prefs.getInt(_dismissedAtKey);
      if (dismissedVersion == null ||
          dismissedAtMs == null ||
          dismissedVersion != version) {
        return false;
      }
      final elapsed = _nowProvider().difference(
        DateTime.fromMillisecondsSinceEpoch(dismissedAtMs),
      );
      return !elapsed.isNegative && elapsed < _cooldown;
    } catch (_) {
      return false;
    }
  }
}
