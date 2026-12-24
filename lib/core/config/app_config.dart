abstract final class AppConfig {
  static const String firebaseProjectId = 'perdon-por-pasarme-jrb';
  static const String usersCollection = 'users';
  static const String devicesCollection = 'devices';
  static const String appRulesSubcollection = 'app_rules';
  static const String apologyVideosCollection = 'apology_videos';
  static const String apologyStorageFolder = 'apology_videos';
  static const int apologyDurationSeconds = 10;
  static const int gracePeriodMinutes = 1;

  static const bool firebaseCloudEnabled = bool.fromEnvironment(
    'ENABLE_FIREBASE_CLOUD',
    defaultValue: true,
  );
}
