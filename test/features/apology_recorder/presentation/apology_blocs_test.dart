import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:perdon_por_pasarme/core/design_system/theme_cubit.dart';
import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/features/apology_gallery/presentation/bloc/apology_gallery_bloc.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/repositories/apology_repository.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/get_apology_records_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/retry_apology_sync_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/save_apology_record_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/presentation/bloc/apology_recorder_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _MockApologyRepository extends Mock implements ApologyRepository {}

void main() {
  late _MockApologyRepository repository;
  final fixedNow = DateTime(2026, 6, 15, 19);

  ApologyVideoRecord buildRecord({
    String id = 'apology-1',
    ApologySyncStatus syncStatus = ApologySyncStatus.pendingSync,
  }) {
    return ApologyVideoRecord(
      id: id,
      packageName: 'com.instagram.android',
      appLabel: 'Instagram',
      localFilePath: '/tmp/apology_1.mp4',
      daysRemainingAtAttempt: 3,
      syncStatus: syncStatus,
      createdAt: fixedNow,
    );
  }

  setUpAll(() {
    registerFallbackValue(buildRecord());
  });

  setUp(() {
    repository = _MockApologyRepository();
  });

  group('ApologyRecorderBloc', () {
    ApologyRecorderBloc buildBloc() {
      return ApologyRecorderBloc(
        saveApologyRecord: SaveApologyRecordUseCase(repository),
      );
    }

    test('ApologyRecorderState computes progress and formattedCountdown', () {
      const initial = ApologyRecorderState();
      expect(initial.progress, 0.0);
      expect(initial.formattedCountdown, '00:10');
      expect(initial.isRecording, isFalse);
      expect(initial.isFinished, isFalse);

      final mid = initial.copyWith(
        phase: ApologyRecorderPhase.recording,
        secondsRemaining: 4,
      );
      expect(mid.progress, 0.6);
      expect(mid.formattedCountdown, '00:04');
      expect(mid.isRecording, isTrue);

      const zeroTotal = ApologyRecorderState(totalSeconds: 0);
      expect(zeroTotal.progress, 1.0);
    });

    blocTest<ApologyRecorderBloc, ApologyRecorderState>(
      'transitions preparing -> recording -> countdown ticks -> saving -> completed -> reset',
      build: () {
        final saved = buildRecord(syncStatus: ApologySyncStatus.synced);
        when(() => repository.saveRecord(any())).thenAnswer(
          (_) async => Success<ApologyVideoRecord, Failure>(saved),
        );
        return buildBloc();
      },
      act: (bloc) {
        bloc
          ..add(const ApologyRecorderPrepared())
          ..add(const ApologyRecordingStarted(cameraUnavailable: true))
          ..add(const ApologyCountdownTicked(7))
          ..add(ApologyRecordSaveRequested(buildRecord()))
          ..add(const ApologyRecorderReset());
      },
      expect: () => <ApologyRecorderState>[
        const ApologyRecorderState(phase: ApologyRecorderPhase.preparing),
        const ApologyRecorderState(
          phase: ApologyRecorderPhase.recording,
          cameraUnavailable: true,
        ),
        const ApologyRecorderState(
          phase: ApologyRecorderPhase.recording,
          secondsRemaining: 7,
          cameraUnavailable: true,
        ),
        const ApologyRecorderState(
          phase: ApologyRecorderPhase.saving,
          secondsRemaining: 0,
          cameraUnavailable: true,
        ),
        ApologyRecorderState(
          phase: ApologyRecorderPhase.completed,
          secondsRemaining: 0,
          cameraUnavailable: true,
          savedRecord: buildRecord(syncStatus: ApologySyncStatus.synced),
        ),
        const ApologyRecorderState(),
      ],
    );

    blocTest<ApologyRecorderBloc, ApologyRecorderState>(
      'emits failure phase when SaveApologyRecordUseCase returns Err',
      build: () {
        when(() => repository.saveRecord(any())).thenAnswer(
          (_) async => const Err<ApologyVideoRecord, Failure>(
            StorageFailure('No space'),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(ApologyRecordSaveRequested(buildRecord())),
      expect: () => const <ApologyRecorderState>[
        ApologyRecorderState(
          phase: ApologyRecorderPhase.saving,
          secondsRemaining: 0,
        ),
        ApologyRecorderState(
          phase: ApologyRecorderPhase.failure,
          secondsRemaining: 0,
          errorMessage: 'No space',
        ),
      ],
    );
  });

  group('ApologyGalleryBloc', () {
    ApologyGalleryBloc buildBloc() {
      return ApologyGalleryBloc(
        getApologyRecords: GetApologyRecordsUseCase(repository),
        retryApologySync: RetryApologySyncUseCase(repository),
      );
    }

    blocTest<ApologyGalleryBloc, ApologyGalleryState>(
      'loads records and exposes pendingCount/hasPendingSync',
      build: () {
        when(() => repository.getRecords()).thenAnswer(
          (_) async => Success<List<ApologyVideoRecord>, Failure>([
            buildRecord(id: 'a1'),
            buildRecord(id: 'a2', syncStatus: ApologySyncStatus.synced),
          ]),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const ApologyGalleryLoaded()),
      expect: () => <ApologyGalleryState>[
        const ApologyGalleryState(status: ApologyGalleryStatus.loading),
        ApologyGalleryState(
          status: ApologyGalleryStatus.loaded,
          records: [
            buildRecord(id: 'a1'),
            buildRecord(id: 'a2', syncStatus: ApologySyncStatus.synced),
          ],
        ),
      ],
      verify: (bloc) {
        expect(bloc.state.pendingCount, 1);
        expect(bloc.state.hasPendingSync, isTrue);
      },
    );

    blocTest<ApologyGalleryBloc, ApologyGalleryState>(
      'retries pending sync, reloads records, and clears feedback',
      build: () {
        when(() => repository.retryPendingSync()).thenAnswer(
          (_) async => const Success<int, Failure>(1),
        );
        when(() => repository.getRecords()).thenAnswer(
          (_) async => Success<List<ApologyVideoRecord>, Failure>([
            buildRecord(id: 'a1', syncStatus: ApologySyncStatus.synced),
          ]),
        );
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(const ApologyGallerySyncRetried());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const ApologyGalleryFeedbackCleared());
      },
      verify: (bloc) {
        expect(bloc.state.status, ApologyGalleryStatus.loaded);
        expect(bloc.state.hasPendingSync, isFalse);
        expect(bloc.state.lastSyncedCount, isNull);
      },
    );

    blocTest<ApologyGalleryBloc, ApologyGalleryState>(
      'emits failure on load error and loaded+errorMessage on sync error',
      build: () {
        when(() => repository.getRecords()).thenAnswer(
          (_) async => const Err<List<ApologyVideoRecord>, Failure>(
            CacheFailure('Read error'),
          ),
        );
        when(() => repository.retryPendingSync()).thenAnswer(
          (_) async => const Err<int, Failure>(ServerFailure('Sync error')),
        );
        return buildBloc();
      },
      act: (bloc) {
        bloc
          ..add(const ApologyGalleryLoaded())
          ..add(const ApologyGallerySyncRetried());
      },
      expect: () => const <ApologyGalleryState>[
        ApologyGalleryState(status: ApologyGalleryStatus.loading),
        ApologyGalleryState(
          status: ApologyGalleryStatus.failure,
          errorMessage: 'Read error',
        ),
        ApologyGalleryState(status: ApologyGalleryStatus.syncing),
        ApologyGalleryState(
          status: ApologyGalleryStatus.loaded,
          errorMessage: 'Sync error',
        ),
      ],
    );
  });

  group('ThemeCubit', () {
    test('defaults to ThemeMode.system and persists Sistema / Claro / Oscuro', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();

      final cubit = ThemeCubit(prefs);
      expect(cubit.state, ThemeMode.system);

      await cubit.setThemeMode(ThemeMode.light);
      expect(cubit.state, ThemeMode.light);
      expect(prefs.getString(ThemeCubit.storageKey), 'light');
      await cubit.close();

      final restoredLight = ThemeCubit(prefs);
      expect(restoredLight.state, ThemeMode.light);

      await restoredLight.setThemeMode(ThemeMode.dark);
      expect(restoredLight.state, ThemeMode.dark);
      expect(prefs.getString(ThemeCubit.storageKey), 'dark');
      await restoredLight.close();

      final restoredDark = ThemeCubit(prefs);
      expect(restoredDark.state, ThemeMode.dark);

      await restoredDark.setThemeMode(ThemeMode.system);
      expect(restoredDark.state, ThemeMode.system);
      expect(prefs.getString(ThemeCubit.storageKey), 'system');
      await restoredDark.close();
    });
  });
}
