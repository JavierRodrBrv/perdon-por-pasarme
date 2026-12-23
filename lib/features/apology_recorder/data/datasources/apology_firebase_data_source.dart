import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:perdon_por_pasarme/core/config/app_config.dart';
import 'package:perdon_por_pasarme/core/error/exceptions.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/data/models/apology_video_record_model.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/entities/apology_video_record.dart';

abstract interface class ApologyFirebaseDataSource {
  bool get isAvailable;

  Future<ApologyVideoRecordModel> uploadRecord(ApologyVideoRecordModel record);

  Future<List<ApologyVideoRecordModel>> fetchOwnRecords();
}

final class ApologyFirebaseDataSourceImpl implements ApologyFirebaseDataSource {
  static final RegExp _unsafeIdPattern = RegExp(r'[^A-Za-z0-9_-]');

  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;
  final FirebaseStorage? _storage;
  final bool _isCloudAvailable;

  const ApologyFirebaseDataSourceImpl({
    this._auth,
    this._firestore,
    this._storage,
    this._isCloudAvailable = false,
  });

  @override
  bool get isAvailable =>
      _isCloudAvailable && _auth != null && _firestore != null;

  @override
  Future<ApologyVideoRecordModel> uploadRecord(
    ApologyVideoRecordModel record,
  ) async {
    if (!isAvailable) {
      throw const ServerException(
        'Firebase cloud sync is disabled or unavailable',
        code: 'CLOUD_UNAVAILABLE',
      );
    }

    try {
      final uid = await _ensureAuthenticatedUid();
      final remoteStoragePath = await _tryUploadVideoToStorage(
        uid: uid,
        record: record,
      );

      final documentId = record.id.trim();
      await _firestore!
          .collection(AppConfig.apologyVideosCollection)
          .doc(documentId)
          .set(
            record.toFirestoreMap(
              userId: uid,
              remoteStoragePathOverride: remoteStoragePath,
            ),
          );

      return record.copyWith(
        remoteStoragePath: remoteStoragePath,
        clearRemoteStoragePath: remoteStoragePath == null,
        syncStatus: ApologySyncStatus.synced,
      );
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthException(
        error.message ?? 'Firebase authentication failed',
        code: error.code,
      );
    } on FirebaseException catch (error) {
      throw ServerException(
        error.message ?? 'Failed to upload apology record to Firestore',
        code: error.code,
      );
    } catch (error) {
      throw ServerException(
        'Unexpected Firebase error while uploading apology record: $error',
      );
    }
  }

  @override
  Future<List<ApologyVideoRecordModel>> fetchOwnRecords() async {
    if (!isAvailable) {
      return const <ApologyVideoRecordModel>[];
    }

    try {
      final uid = await _ensureAuthenticatedUid();
      final snapshot = await _firestore!
          .collection(AppConfig.apologyVideosCollection)
          .where('userId', isEqualTo: uid)
          .limit(100)
          .get();

      final records = <ApologyVideoRecordModel>[];
      for (final doc in snapshot.docs) {
        try {
          records.add(
            ApologyVideoRecordModel.fromFirestoreMap(doc.id, doc.data()),
          );
        } on FormatException {
          continue;
        }
      }
      records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return records;
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthException(
        error.message ?? 'Firebase authentication failed',
        code: error.code,
      );
    } on FirebaseException catch (error) {
      throw ServerException(
        error.message ?? 'Failed to fetch apology records from Firestore',
        code: error.code,
      );
    } catch (error) {
      throw ServerException(
        'Unexpected Firebase error while fetching apology records: $error',
      );
    }
  }

  Future<String?> _tryUploadVideoToStorage({
    required String uid,
    required ApologyVideoRecordModel record,
  }) async {
    final existingRemote = record.remoteStoragePath?.trim();
    if (existingRemote != null && existingRemote.isNotEmpty) {
      return existingRemote;
    }

    final storage = _storage;
    final localPath = record.localFilePath.trim();
    if (storage == null || localPath.isEmpty) {
      return null;
    }

    try {
      final file = File(localPath);
      if (!await file.exists()) {
        return null;
      }

      final sanitizedId = _sanitizeFileId(record.id);
      final targetPath = '${AppConfig.apologyStorageFolder}/$uid/$sanitizedId.mp4';
      final ref = storage.ref(targetPath);
      await ref.putFile(
        file,
        SettableMetadata(contentType: 'video/mp4'),
      );
      return targetPath;
    } catch (_) {
      // Graceful fallback when Firebase Storage is unavailable on Spark plan.
      return null;
    }
  }

  Future<String> _ensureAuthenticatedUid() async {
    final auth = _auth!;
    final currentUser = auth.currentUser;
    if (currentUser != null) {
      return currentUser.uid;
    }
    final credential = await auth.signInAnonymously();
    final uid = credential.user?.uid;
    if (uid == null || uid.isEmpty) {
      throw const AuthException(
        'Anonymous Firebase sign-in returned no user UID',
        code: 'ANONYMOUS_AUTH_EMPTY_UID',
      );
    }
    return uid;
  }

  String _sanitizeFileId(String rawId) {
    final sanitized = rawId.trim().replaceAll(_unsafeIdPattern, '_');
    return sanitized.isEmpty ? 'apology' : sanitized;
  }
}
