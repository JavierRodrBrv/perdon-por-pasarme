import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:perdon_por_pasarme/core/domain/result.dart';
import 'package:perdon_por_pasarme/core/error/exceptions.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/data/datasources/apology_firebase_data_source.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/data/datasources/apology_local_data_source.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/data/models/apology_video_record_model.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/data/repositories/apology_repository_impl.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/repositories/apology_repository.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/get_apology_records_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/retry_apology_sync_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/save_apology_record_usecase.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _MockApologyRepository extends Mock implements ApologyRepository {}

final class _MockApologyFirebaseDataSource extends Mock
    implements ApologyFirebaseDataSource {}

final class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

final class _MockUser extends Mock implements User {}

final class _MockUserCredential extends Mock implements UserCredential {}

// ignore: subtype_of_sealed_class
final class _MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

// ignore: subtype_of_sealed_class
final class _MockCollectionReference extends Mock
    implements CollectionReference<Map<String, Object?>> {}

// ignore: subtype_of_sealed_class
final class _MockDocumentReference extends Mock
    implements DocumentReference<Map<String, Object?>> {}

// ignore: subtype_of_sealed_class
final class _MockQuery extends Mock implements Query<Map<String, Object?>> {}

// ignore: subtype_of_sealed_class
final class _MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, Object?>> {}

// ignore: subtype_of_sealed_class
final class _MockQueryDocumentSnapshot extends Mock
    implements QueryDocumentSnapshot<Map<String, Object?>> {}

void main() {
  final baseTime = DateTime(2026, 6, 15, 18, 30);

  ApologyVideoRecord buildRecord({
    String id = 'apology-1',
    String packageName = 'com.instagram.android',
    String appLabel = 'Instagram',
    String localFilePath = '/tmp/apology_1.mp4',
    String? remoteStoragePath,
    int durationSeconds = 10,
    int daysRemainingAtAttempt = 3,
    ApologyVisibility visibility = ApologyVisibility.privateOnly,
    ApologySyncStatus syncStatus = ApologySyncStatus.pendingSync,
    DateTime? createdAt,
  }) {
    return ApologyVideoRecord(
      id: id,
      packageName: packageName,
      appLabel: appLabel,
      localFilePath: localFilePath,
      remoteStoragePath: remoteStoragePath,
      durationSeconds: durationSeconds,
      daysRemainingAtAttempt: daysRemainingAtAttempt,
      visibility: visibility,
      syncStatus: syncStatus,
      createdAt: createdAt ?? baseTime,
    );
  }

  setUpAll(() {
    registerFallbackValue(buildRecord());
    registerFallbackValue(ApologyVideoRecordModel.fromEntity(buildRecord()));
  });

  group('ApologyVideoRecord entity & UseCases', () {
    test('entity flags isSynced, needsSync, and copyWith', () {
      final pending = buildRecord();
      expect(pending.isSynced, isFalse);
      expect(pending.needsSync, isTrue);

      final synced = pending.copyWith(
        remoteStoragePath: 'apology_videos/uid/apology-1.mp4',
        syncStatus: ApologySyncStatus.synced,
      );
      expect(synced.isSynced, isTrue);
      expect(synced.needsSync, isFalse);
      expect(synced.remoteStoragePath, 'apology_videos/uid/apology-1.mp4');

      final cleared = synced.copyWith(clearRemoteStoragePath: true);
      expect(cleared.remoteStoragePath, isNull);
    });

    test('SaveApologyRecordUseCase validates metadata, path, and duration', () async {
      final repo = _MockApologyRepository();
      final useCase = SaveApologyRecordUseCase(repo);

      expect(
        (await useCase(buildRecord(id: ' '))).failureOrNull,
        isA<ValidationFailure>(),
      );
      expect(
        (await useCase(buildRecord(packageName: ''))).failureOrNull,
        isA<ValidationFailure>(),
      );
      expect(
        (await useCase(buildRecord(localFilePath: '  '))).failureOrNull,
        isA<ValidationFailure>(),
      );
      expect(
        (await useCase(buildRecord(durationSeconds: 0))).failureOrNull,
        isA<ValidationFailure>(),
      );
      verifyNever(() => repo.saveRecord(any()));

      final valid = buildRecord();
      when(() => repo.saveRecord(valid)).thenAnswer(
        (_) async => Success<ApologyVideoRecord, Failure>(valid),
      );
      expect(await useCase(valid), Success<ApologyVideoRecord, Failure>(valid));
    });

    test('GetApologyRecordsUseCase and RetryApologySyncUseCase delegate to repository', () async {
      final repo = _MockApologyRepository();
      final records = [buildRecord()];
      when(() => repo.getRecords()).thenAnswer(
        (_) async => Success<List<ApologyVideoRecord>, Failure>(records),
      );
      when(() => repo.retryPendingSync()).thenAnswer(
        (_) async => const Success<int, Failure>(2),
      );

      expect(
        await GetApologyRecordsUseCase(repo)(const NoParams()),
        Success<List<ApologyVideoRecord>, Failure>(records),
      );
      expect(
        await RetryApologySyncUseCase(repo)(const NoParams()),
        const Success<int, Failure>(2),
      );
    });
  });

  group('ApologyVideoRecordModel', () {
    test('round-trips JSON and Firestore maps and parses visibility/sync states', () {
      final model = ApologyVideoRecordModel.fromEntity(
        buildRecord(
          remoteStoragePath: 'apology_videos/u1/apology-1.mp4',
          visibility: ApologyVisibility.publicFeed,
          syncStatus: ApologySyncStatus.synced,
        ),
      );
      final fromJson = ApologyVideoRecordModel.fromJson(model.toJson());
      expect(fromJson.toEntity(), model.toEntity());

      final fsMap = model.toFirestoreMap(userId: 'user-123');
      expect(fsMap['userId'], 'user-123');
      expect(fsMap['visibility'], 'public');
      expect(fsMap['createdAt'], isA<Timestamp>());

      final fromFs = ApologyVideoRecordModel.fromFirestoreMap(
        'apology-1',
        <String, Object?>{
          'packageName': 'com.instagram.android',
          'appLabel': 'Instagram',
          'localFilePath': '/tmp/apology_1.mp4',
          'remoteStoragePath': 'apology_videos/u1/apology-1.mp4',
          'durationSeconds': 10,
          'daysRemainingAtAttempt': 3,
          'visibility': 'public',
          'createdAt': Timestamp.fromDate(baseTime),
        },
      );
      expect(fromFs.syncStatus, ApologySyncStatus.synced);
      expect(fromFs.visibility, ApologyVisibility.publicFeed);

      final failedParsed = ApologyVideoRecordModel.fromJson(<String, Object?>{
        'id': 'a2',
        'packageName': 'com.app',
        'syncStatus': 'failed',
      });
      expect(failedParsed.syncStatus, ApologySyncStatus.failed);
      expect(failedParsed.appLabel, 'com.app');
      expect(failedParsed.durationSeconds, 10);

      expect(
        () => ApologyVideoRecordModel.fromJson(<String, Object?>{'id': 'only'}),
        throwsFormatException,
      );
      expect(
        () => ApologyVideoRecordModel.fromFirestoreMap('', <String, Object?>{}),
        throwsFormatException,
      );
    });
  });

  group('ApologyLocalDataSourceImpl & FirebaseDataSource unavailable', () {
    test('sorts records newest first, upserts existing id, and throws CacheException on corruption', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final dataSource = ApologyLocalDataSourceImpl(prefs);

      expect(await dataSource.getRecords(), isEmpty);

      final older = ApologyVideoRecordModel.fromEntity(
        buildRecord(id: 'old', createdAt: baseTime),
      );
      final newer = ApologyVideoRecordModel.fromEntity(
        buildRecord(
          id: 'new',
          createdAt: baseTime.add(const Duration(minutes: 5)),
        ),
      );
      await dataSource.upsertRecord(older);
      await dataSource.upsertRecord(newer);

      final loaded = await dataSource.getRecords();
      expect(loaded.map((r) => r.id).toList(), ['new', 'old']);

      await dataSource.upsertRecord(
        older.copyWith(syncStatus: ApologySyncStatus.synced),
      );
      final updated = await dataSource.getRecords();
      expect(updated.length, 2);
      expect(
        updated.firstWhere((r) => r.id == 'old').syncStatus,
        ApologySyncStatus.synced,
      );

      await prefs.setString(ApologyLocalDataSourceImpl.storageKey, 'not-a-list');
      await expectLater(dataSource.getRecords(), throwsA(isA<CacheException>()));
    });

    test('ApologyFirebaseDataSourceImpl handles disabled state, upload, fetchOwnRecords, and errors', () async {
      const disabledDs = ApologyFirebaseDataSourceImpl();
      expect(disabledDs.isAvailable, isFalse);
      expect(await disabledDs.fetchOwnRecords(), isEmpty);
      await expectLater(
        disabledDs.uploadRecord(ApologyVideoRecordModel.fromEntity(buildRecord())),
        throwsA(isA<ServerException>()),
      );

      final auth = _MockFirebaseAuth();
      final firestore = _MockFirebaseFirestore();
      final collection = _MockCollectionReference();
      final docRef = _MockDocumentReference();
      final query = _MockQuery();
      final snapshot = _MockQuerySnapshot();
      final docSnap = _MockQueryDocumentSnapshot();
      final user = _MockUser();
      final credential = _MockUserCredential();

      when(() => user.uid).thenReturn('uid-99');
      when(() => credential.user).thenReturn(user);
      when(() => auth.currentUser).thenReturn(null);
      when(() => auth.signInAnonymously()).thenAnswer((_) async => credential);

      when(() => firestore.collection('apology_videos')).thenReturn(collection);
      when(() => collection.doc(any())).thenReturn(docRef);
      when(() => docRef.set(any())).thenAnswer((_) async {});
      when(
        () => collection.where('userId', isEqualTo: 'uid-99'),
      ).thenReturn(query);
      when(() => query.limit(100)).thenReturn(query);
      when(() => query.get()).thenAnswer((_) async => snapshot);
      when(() => snapshot.docs).thenReturn([docSnap]);
      when(() => docSnap.id).thenReturn('apology-1');
      when(() => docSnap.data()).thenReturn(<String, Object?>{
        'packageName': 'com.instagram.android',
        'appLabel': 'Instagram',
        'localFilePath': '/tmp/apology_1.mp4',
        'durationSeconds': 10,
        'daysRemainingAtAttempt': 3,
        'visibility': 'private',
        'createdAt': Timestamp.fromDate(baseTime),
      });

      final ds = ApologyFirebaseDataSourceImpl(
        auth: auth,
        firestore: firestore,
        isCloudAvailable: true,
      );
      expect(ds.isAvailable, isTrue);

      final uploaded = await ds.uploadRecord(
        ApologyVideoRecordModel.fromEntity(buildRecord()),
      );
      expect(uploaded.syncStatus, ApologySyncStatus.synced);
      verify(() => docRef.set(any())).called(1);

      when(() => auth.currentUser).thenReturn(user);
      final fetched = await ds.fetchOwnRecords();
      expect(fetched.length, 1);
      expect(fetched.first.id, 'apology-1');

      when(() => docRef.set(any())).thenThrow(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );
      await expectLater(
        ds.uploadRecord(ApologyVideoRecordModel.fromEntity(buildRecord())),
        throwsA(isA<ServerException>()),
      );

      when(() => query.get()).thenThrow(
        FirebaseAuthException(code: 'network-request-failed'),
      );
      await expectLater(ds.fetchOwnRecords(), throwsA(isA<AuthException>()));
    });
  });

  group('ApologyRepositoryImpl offline-first & retryPendingSync', () {
    late ApologyLocalDataSourceImpl localDataSource;
    late _MockApologyFirebaseDataSource firebaseDataSource;
    late ApologyRepositoryImpl repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      localDataSource = ApologyLocalDataSourceImpl(prefs);
      firebaseDataSource = _MockApologyFirebaseDataSource();
      repository = ApologyRepositoryImpl(
        localDataSource: localDataSource,
        firebaseDataSource: firebaseDataSource,
      );
    });

    test('saveRecord stores locally as pendingSync when cloud upload fails', () async {
      when(() => firebaseDataSource.isAvailable).thenReturn(true);
      when(() => firebaseDataSource.uploadRecord(any())).thenThrow(
        const ServerException('No connection'),
      );

      final result = await repository.saveRecord(buildRecord());

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull!.syncStatus, ApologySyncStatus.pendingSync);

      final stored = await repository.getRecords();
      expect(stored.valueOrNull!.length, 1);
      expect(stored.valueOrNull!.first.needsSync, isTrue);
    });

    test('saveRecord transitions to synced when cloud upload succeeds', () async {
      when(() => firebaseDataSource.isAvailable).thenReturn(true);
      when(() => firebaseDataSource.uploadRecord(any())).thenAnswer(
        (invocation) async {
          final arg =
              invocation.positionalArguments.first as ApologyVideoRecordModel;
          return arg.copyWith(
            remoteStoragePath: 'apology_videos/u1/${arg.id}.mp4',
            syncStatus: ApologySyncStatus.synced,
          );
        },
      );

      final result = await repository.saveRecord(buildRecord());

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull!.isSynced, isTrue);
      expect(
        result.valueOrNull!.remoteStoragePath,
        'apology_videos/u1/apology-1.mp4',
      );
    });

    test('retryPendingSync returns 0 when cloud unavailable and syncs pending queue selectively', () async {
      when(() => firebaseDataSource.isAvailable).thenReturn(false);
      expect(await repository.retryPendingSync(), const Success<int, Failure>(0));

      final syncedRec = ApologyVideoRecordModel.fromEntity(
        buildRecord(id: 'already-synced', syncStatus: ApologySyncStatus.synced),
      );
      final pendingOk = ApologyVideoRecordModel.fromEntity(
        buildRecord(id: 'pending-ok'),
      );
      final pendingFail = ApologyVideoRecordModel.fromEntity(
        buildRecord(id: 'pending-fail'),
      );
      await localDataSource.saveRecords([syncedRec, pendingOk, pendingFail]);

      when(() => firebaseDataSource.isAvailable).thenReturn(true);
      when(() => firebaseDataSource.uploadRecord(any())).thenAnswer(
        (invocation) async {
          final arg =
              invocation.positionalArguments.first as ApologyVideoRecordModel;
          if (arg.id == 'pending-fail') {
            throw const ServerException('Transient error');
          }
          return arg.copyWith(syncStatus: ApologySyncStatus.synced);
        },
      );

      final retryResult = await repository.retryPendingSync();
      expect(retryResult, const Success<int, Failure>(1));

      final all = (await repository.getRecords()).valueOrNull!;
      expect(all.firstWhere((r) => r.id == 'pending-ok').isSynced, isTrue);
      expect(all.firstWhere((r) => r.id == 'pending-fail').needsSync, isTrue);
    });
  });
}
