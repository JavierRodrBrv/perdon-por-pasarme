import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:perdon_por_pasarme/core/config/app_config.dart';
import 'package:perdon_por_pasarme/core/error/exceptions.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/models/monitored_app_rule_model.dart';

abstract interface class AppRulesFirebaseDataSource {
  bool get isAvailable;

  Future<List<MonitoredAppRuleModel>> fetchRules();

  Future<void> upsertRule(MonitoredAppRuleModel rule);

  Future<void> deleteRule(String packageName);
}

final class AppRulesFirebaseDataSourceImpl
    implements AppRulesFirebaseDataSource {
  static final RegExp _sha256Pattern = RegExp(r'^[a-f0-9]{64}$');

  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;
  final bool _isCloudAvailable;
  final Future<String?> Function()? _resolveDeviceId;
  String? _cachedDeviceId;

  AppRulesFirebaseDataSourceImpl({
    this._auth,
    this._firestore,
    this._isCloudAvailable = false,
    this._resolveDeviceId,
  });

  @override
  bool get isAvailable =>
      _isCloudAvailable && _auth != null && _firestore != null;

  @override
  Future<List<MonitoredAppRuleModel>> fetchRules() async {
    if (!isAvailable) {
      return const <MonitoredAppRuleModel>[];
    }
    try {
      final uid = await _ensureAuthenticatedUid();
      final collection = await _rulesCollection(uid);
      final snapshot = await collection.get();
      final rules = <MonitoredAppRuleModel>[];
      for (final doc in snapshot.docs) {
        try {
          rules.add(MonitoredAppRuleModel.fromFirestoreMap(doc.id, doc.data()));
        } on FormatException {
          continue;
        }
      }
      return rules;
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthException(
        error.message ?? 'Firebase authentication failed',
        code: error.code,
      );
    } on FirebaseException catch (error) {
      throw ServerException(
        error.message ?? 'Failed to fetch app rules from Firestore',
        code: error.code,
      );
    } catch (error) {
      throw ServerException(
        'Unexpected Firestore error while fetching app rules: $error',
      );
    }
  }

  @override
  Future<void> upsertRule(MonitoredAppRuleModel rule) async {
    if (!isAvailable) {
      return;
    }
    try {
      final uid = await _ensureAuthenticatedUid();
      final collection = await _rulesCollection(uid);
      await collection
          .doc(rule.packageName.trim())
          .set(rule.toFirestoreMap());
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthException(
        error.message ?? 'Firebase authentication failed',
        code: error.code,
      );
    } on FirebaseException catch (error) {
      throw ServerException(
        error.message ?? 'Failed to sync app rule to Firestore',
        code: error.code,
      );
    } catch (error) {
      throw ServerException(
        'Unexpected Firestore error while syncing app rule: $error',
      );
    }
  }

  @override
  Future<void> deleteRule(String packageName) async {
    if (!isAvailable) {
      return;
    }
    final normalizedPackage = packageName.trim();
    if (normalizedPackage.isEmpty) {
      return;
    }
    try {
      final uid = await _ensureAuthenticatedUid();
      final collection = await _rulesCollection(uid);
      await collection.doc(normalizedPackage).delete();
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthException(
        error.message ?? 'Firebase authentication failed',
        code: error.code,
      );
    } on FirebaseException catch (error) {
      throw ServerException(
        error.message ?? 'Failed to delete app rule from Firestore',
        code: error.code,
      );
    } catch (error) {
      throw ServerException(
        'Unexpected Firestore error while deleting app rule: $error',
      );
    }
  }

  Future<CollectionReference<Map<String, Object?>>> _rulesCollection(
    String uid,
  ) async {
    final deviceId = await _getValidDeviceId();
    if (deviceId != null) {
      return _firestore!
          .collection(AppConfig.devicesCollection)
          .doc(deviceId)
          .collection(AppConfig.appRulesSubcollection);
    }
    return _firestore!
        .collection(AppConfig.usersCollection)
        .doc(uid)
        .collection(AppConfig.appRulesSubcollection);
  }

  Future<String?> _getValidDeviceId() async {
    if (_cachedDeviceId != null) {
      return _cachedDeviceId;
    }
    final resolver = _resolveDeviceId;
    if (resolver == null) {
      return null;
    }
    try {
      final raw = (await resolver())?.trim().toLowerCase();
      if (raw != null && _sha256Pattern.hasMatch(raw)) {
        _cachedDeviceId = raw;
        return raw;
      }
    } catch (_) {
      return null;
    }
    return null;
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
}
