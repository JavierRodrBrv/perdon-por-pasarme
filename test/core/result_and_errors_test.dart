import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/error_mappers.dart';
import 'package:perdon_por_pasarme/core/error/exceptions.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/security/log_sanitizer.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';

void main() {
  group('Result', () {
    test('Success exposes value, fold, map, and value equality', () {
      const result = Success<int, Failure>(21);

      expect(result.isSuccess, isTrue);
      expect(result.isErr, isFalse);
      expect(result.valueOrNull, 21);
      expect(result.failureOrNull, isNull);
      expect(result.fold((_) => -1, (value) => value * 2), 42);
      expect(result.map((value) => '$value'), const Success<String, Failure>('21'));
      expect(result, const Success<int, Failure>(21));
    });

    test('Err exposes failure, fold, map propagation, and value equality', () {
      const failure = CacheFailure('Disk full');
      const result = Err<int, Failure>(failure);

      expect(result.isSuccess, isFalse);
      expect(result.isErr, isTrue);
      expect(result.valueOrNull, isNull);
      expect(result.failureOrNull, failure);
      expect(result.fold((err) => err.code, (_) => 'ok'), 'CACHE_ERROR');
      expect(
        result.map((value) => value.toString()),
        const Err<String, Failure>(failure),
      );
      expect(result, const Err<int, Failure>(failure));
    });

    test('NoParams supports const equality', () {
      expect(const NoParams(), const NoParams());
      expect(const NoParams().props, isEmpty);
    });
  });

  group('Failures & Exceptions', () {
    test('all Failure subclasses expose default codes, severities, and props', () {
      const failures = <Failure>[
        NetworkFailure('net'),
        ServerFailure('srv'),
        CacheFailure('cache'),
        ValidationFailure('val'),
        PermissionFailure('perm'),
        PlatformChannelFailure('plat'),
        CameraFailure('cam'),
        StorageFailure('store'),
        LockoutActiveFailure('lock'),
        AuthFailure('auth'),
        UnknownFailure('unk'),
      ];

      expect(failures[0].code, 'NETWORK_ERROR');
      expect(failures[0].severity, FailureSeverity.warning);
      expect(failures[1].code, 'SERVER_ERROR');
      expect(failures[2].code, 'CACHE_ERROR');
      expect(failures[3].code, 'VALIDATION_ERROR');
      expect(failures[4].code, 'PERMISSION_DENIED');
      expect(failures[5].code, 'PLATFORM_CHANNEL_ERROR');
      expect(failures[6].code, 'CAMERA_ERROR');
      expect(failures[7].code, 'STORAGE_ERROR');
      expect(failures[8].code, 'LOCKOUT_ACTIVE');
      expect(failures[9].code, 'AUTH_ERROR');
      expect(failures[10].code, 'UNKNOWN_ERROR');
      expect(failures[10].severity, FailureSeverity.critical);
      expect(const CacheFailure('a'), const CacheFailure('a'));
      expect(const CacheFailure('a'), isNot(const CacheFailure('b')));
    });

    test('AppException.toString formats runtimeType, code, and message', () {
      const exception = ServerException('Down', code: '503');
      expect(
        exception.toString(),
        'ServerException(code: 503, message: Down)',
      );
    });
  });

  group('LogSanitizer', () {
    test('returns empty string unchanged', () {
      expect(LogSanitizer.sanitize(''), '');
    });

    test('redacts Bearer tokens, JWTs, secret key-value pairs, and emails', () {
      const raw =
          'Header Bearer abc.def_123== '
          'jwt=eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjMifQ.sig_456 '
          'api_key=superSecretValue token:myToken123 '
          'contact=user.test@example.com';

      final sanitized = LogSanitizer.sanitize(raw);

      expect(sanitized, contains('Bearer [REDACTED]'));
      expect(sanitized, contains('[REDACTED_JWT]'));
      expect(sanitized, contains('api_key=[REDACTED]'));
      expect(sanitized, contains('token:[REDACTED]'));
      expect(sanitized, contains('[REDACTED_EMAIL]'));
      expect(sanitized, isNot(contains('superSecretValue')));
      expect(sanitized, isNot(contains('myToken123')));
      expect(sanitized, isNot(contains('user.test@example.com')));
    });

    test('sanitizeMap masks sensitive keys and recursively sanitizes nested maps', () {
      final result = LogSanitizer.sanitizeMap(<String, Object?>{
        'password': 'plain',
        'user_email': 'john@doe.com',
        'api_key': 'secret',
        'note': 'Contact admin@domain.org with Bearer xyz123',
        'count': 5,
        'nested': <String, Object?>{
          'authToken': 'tok',
          'message': 'Safe text',
        },
      });

      expect(result['password'], '[REDACTED]');
      expect(result['user_email'], '[REDACTED]');
      expect(result['api_key'], '[REDACTED]');
      expect(result['note'], 'Contact [REDACTED_EMAIL] with Bearer [REDACTED]');
      expect(result['count'], 5);
      expect(
        result['nested'],
        <String, Object?>{
          'authToken': '[REDACTED]',
          'message': 'Safe text',
        },
      );
    });
  });

  group('ErrorMapper', () {
    test('returns existing Failure directly', () {
      const failure = LockoutActiveFailure('Locked');
      expect(ErrorMapper.mapException(failure), failure);
    });

    test('maps every AppException and standard Dart exception with sanitization', () {
      expect(
        ErrorMapper.mapException(
          const ServerException('Err for a@b.com', code: 'S1'),
        ),
        const ServerFailure('Err for [REDACTED_EMAIL]', code: 'S1'),
      );
      expect(
        ErrorMapper.mapException(const NetworkException('Offline')),
        const NetworkFailure('Offline'),
      );
      expect(
        ErrorMapper.mapException(const CacheException('Corrupt', code: 'C1')),
        const CacheFailure('Corrupt', code: 'C1'),
      );
      expect(
        ErrorMapper.mapException(const PermissionException('Denied')),
        const PermissionFailure('Denied'),
      );
      expect(
        ErrorMapper.mapException(
          const PlatformBridgeException('No bridge', code: 'MISSING_PLUGIN'),
        ),
        const PlatformChannelFailure('No bridge', code: 'MISSING_PLUGIN'),
      );
      expect(
        ErrorMapper.mapException(const CameraHardwareException('No cam')),
        const CameraFailure('No cam'),
      );
      expect(
        ErrorMapper.mapException(const LocalStorageException('Disk err')),
        const StorageFailure('Disk err'),
      );
      expect(
        ErrorMapper.mapException(const AuthException('Bad token=abc')),
        const AuthFailure('Bad token=[REDACTED]'),
      );
      expect(
        ErrorMapper.mapException(const FormatException('Invalid JSON')),
        const CacheFailure('Invalid JSON'),
      );
      expect(
        ErrorMapper.mapException(ArgumentError('bad arg')),
        isA<ValidationFailure>(),
      );
      expect(
        ErrorMapper.mapException(StateError('unexpected')),
        isA<UnknownFailure>(),
      );
    });

    test('guard wraps successful Future in Success and exceptions in Err', () async {
      final ok = await ErrorMapper.guard(() async => 'done');
      expect(ok, const Success<String, Failure>('done'));

      final err = await ErrorMapper.guard<String>(
        () async => throw const NetworkException('No internet'),
      );
      expect(
        err,
        const Err<String, Failure>(NetworkFailure('No internet')),
      );
    });
  });

  group('AppPalette ThemeExtension', () {
    test('copyWith and lerp preserve and interpolate palette tokens', () {
      final modified = AppPalette.light.copyWith(canvas: const Color(0xFFFFFFFF));
      expect(modified.canvas, const Color(0xFFFFFFFF));
      expect(modified.vermilionRec, AppColors.lightVermilion);

      final half = AppPalette.light.lerp(AppPalette.dark, 0.5);
      expect(
        half.canvas,
        Color.lerp(AppColors.lightCanvas, AppColors.darkCanvas, 0.5),
      );
      expect(AppPalette.light.lerp(null, 0.5), AppPalette.light);
    });
  });
}
