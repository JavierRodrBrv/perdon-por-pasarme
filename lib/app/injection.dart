import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:perdon_por_pasarme/core/config/app_config.dart';
import 'package:perdon_por_pasarme/core/design_system/theme_cubit.dart';
import 'package:perdon_por_pasarme/features/apology_gallery/presentation/bloc/apology_gallery_bloc.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/data/datasources/apology_firebase_data_source.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/data/datasources/apology_local_data_source.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/data/repositories/apology_repository_impl.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/repositories/apology_repository.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/get_apology_records_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/retry_apology_sync_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/domain/usecases/save_apology_record_usecase.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/presentation/bloc/apology_recorder_bloc.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/datasources/app_rules_firebase_data_source.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/datasources/app_rules_local_data_source.dart';
import 'package:perdon_por_pasarme/features/app_rules/data/repositories/app_rules_repository_impl.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/repositories/app_rules_repository.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/delete_app_rule_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/get_installed_apps_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/get_monitored_rules_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/save_app_rule_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/sync_usage_and_lockouts_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/trigger_manual_lockout_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/bloc/app_rules_bloc.dart';
import 'package:perdon_por_pasarme/features/permissions/data/datasources/android_platform_bridge_data_source.dart';
import 'package:perdon_por_pasarme/features/permissions/data/repositories/permissions_repository_impl.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/entities/android_permissions_status.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/repositories/permissions_repository.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/usecases/get_permissions_status_usecase.dart';
import 'package:perdon_por_pasarme/features/permissions/domain/usecases/open_permission_settings_usecase.dart';
import 'package:perdon_por_pasarme/features/permissions/presentation/bloc/permissions_bloc.dart';
import 'package:perdon_por_pasarme/features/updates/data/repositories/github_app_update_repository.dart';
import 'package:perdon_por_pasarme/features/updates/domain/repositories/app_update_repository.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

final GetIt sl = GetIt.instance;

Future<void> configureDependencies({
  required SharedPreferences sharedPreferences,
  required bool firebaseReady,
}) async {
  if (sl.isRegistered<SharedPreferences>()) {
    await sl.reset();
  }

  final cloudEnabled = firebaseReady && AppConfig.firebaseCloudEnabled;
  final FirebaseAuth? firebaseAuth = cloudEnabled
      ? _safeFirebaseAuth()
      : null;
  final FirebaseFirestore? firestore = cloudEnabled ? _safeFirestore() : null;
  final FirebaseStorage? firebaseStorage = cloudEnabled
      ? _safeFirebaseStorage()
      : null;

  // External
  sl.registerSingleton<SharedPreferences>(sharedPreferences);

  // DataSources
  sl.registerLazySingleton<AndroidPlatformBridgeDataSource>(
    () => const AndroidPlatformBridgeDataSourceImpl(),
  );
  sl.registerLazySingleton<AppRulesLocalDataSource>(
    () => AppRulesLocalDataSourceImpl(sl<SharedPreferences>()),
  );
  sl.registerLazySingleton<AppRulesFirebaseDataSource>(
    () => AppRulesFirebaseDataSourceImpl(
      auth: firebaseAuth,
      firestore: firestore,
      isCloudAvailable: cloudEnabled,
      resolveDeviceId: () => sl<AndroidPlatformBridgeDataSource>().getDeviceId(),
    ),
  );
  sl.registerLazySingleton<ApologyLocalDataSource>(
    () => ApologyLocalDataSourceImpl(sl<SharedPreferences>()),
  );
  sl.registerLazySingleton<ApologyFirebaseDataSource>(
    () => ApologyFirebaseDataSourceImpl(
      auth: firebaseAuth,
      firestore: firestore,
      storage: firebaseStorage,
      isCloudAvailable: cloudEnabled,
    ),
  );

  // Repositories
  sl.registerLazySingleton<PermissionsRepository>(
    () => PermissionsRepositoryImpl(
      sl<AndroidPlatformBridgeDataSource>(),
      requestRuntimePermission: _requestRuntimePermission,
    ),
  );
  sl.registerLazySingleton<AppRulesRepository>(
    () => AppRulesRepositoryImpl(
      localDataSource: sl<AppRulesLocalDataSource>(),
      firebaseDataSource: sl<AppRulesFirebaseDataSource>(),
      platformBridge: sl<AndroidPlatformBridgeDataSource>(),
    ),
  );
  sl.registerLazySingleton<ApologyRepository>(
    () => ApologyRepositoryImpl(
      localDataSource: sl<ApologyLocalDataSource>(),
      firebaseDataSource: sl<ApologyFirebaseDataSource>(),
    ),
  );
  sl.registerLazySingleton<AppUpdateRepository>(
    () => GithubAppUpdateRepository(sharedPreferences: sl<SharedPreferences>()),
  );

  // UseCases - Permissions
  sl.registerLazySingleton<GetPermissionsStatusUseCase>(
    () => GetPermissionsStatusUseCase(sl<PermissionsRepository>()),
  );
  sl.registerLazySingleton<OpenPermissionSettingsUseCase>(
    () => OpenPermissionSettingsUseCase(sl<PermissionsRepository>()),
  );

  // UseCases - App Rules
  sl.registerLazySingleton<GetMonitoredRulesUseCase>(
    () => GetMonitoredRulesUseCase(sl<AppRulesRepository>()),
  );
  sl.registerLazySingleton<SaveAppRuleUseCase>(
    () => SaveAppRuleUseCase(sl<AppRulesRepository>()),
  );
  sl.registerLazySingleton<DeleteAppRuleUseCase>(
    () => DeleteAppRuleUseCase(sl<AppRulesRepository>()),
  );
  sl.registerLazySingleton<GetInstalledAppsUseCase>(
    () => GetInstalledAppsUseCase(sl<AppRulesRepository>()),
  );
  sl.registerLazySingleton<SyncUsageAndLockoutsUseCase>(
    () => SyncUsageAndLockoutsUseCase(sl<AppRulesRepository>()),
  );
  sl.registerLazySingleton<TriggerManualLockoutUseCase>(
    () => TriggerManualLockoutUseCase(sl<AppRulesRepository>()),
  );

  // UseCases - Apology Recorder
  sl.registerLazySingleton<GetApologyRecordsUseCase>(
    () => GetApologyRecordsUseCase(sl<ApologyRepository>()),
  );
  sl.registerLazySingleton<SaveApologyRecordUseCase>(
    () => SaveApologyRecordUseCase(sl<ApologyRepository>()),
  );
  sl.registerLazySingleton<RetryApologySyncUseCase>(
    () => RetryApologySyncUseCase(sl<ApologyRepository>()),
  );

  // BLoCs & Cubits (Presentation layer)
  sl.registerFactory<ThemeCubit>(() => ThemeCubit(sl<SharedPreferences>()));
  sl.registerFactory<PermissionsBloc>(
    () => PermissionsBloc(
      getPermissionsStatus: sl<GetPermissionsStatusUseCase>(),
      openPermissionSettings: sl<OpenPermissionSettingsUseCase>(),
    ),
  );
  sl.registerFactory<AppRulesBloc>(
    () => AppRulesBloc(
      getMonitoredRules: sl<GetMonitoredRulesUseCase>(),
      saveAppRule: sl<SaveAppRuleUseCase>(),
      deleteAppRule: sl<DeleteAppRuleUseCase>(),
      getInstalledApps: sl<GetInstalledAppsUseCase>(),
      syncUsageAndLockouts: sl<SyncUsageAndLockoutsUseCase>(),
      triggerManualLockout: sl<TriggerManualLockoutUseCase>(),
      repository: sl<AppRulesRepository>(),
    ),
  );
  sl.registerFactory<ApologyRecorderBloc>(
    () => ApologyRecorderBloc(
      saveApologyRecord: sl<SaveApologyRecordUseCase>(),
    ),
  );
  sl.registerFactory<ApologyGalleryBloc>(
    () => ApologyGalleryBloc(
      getApologyRecords: sl<GetApologyRecordsUseCase>(),
      retryApologySync: sl<RetryApologySyncUseCase>(),
    ),
  );
}

FirebaseAuth? _safeFirebaseAuth() {
  try {
    return FirebaseAuth.instance;
  } catch (_) {
    return null;
  }
}

FirebaseFirestore? _safeFirestore() {
  try {
    return FirebaseFirestore.instance;
  } catch (_) {
    return null;
  }
}

FirebaseStorage? _safeFirebaseStorage() {
  try {
    return FirebaseStorage.instance;
  } catch (_) {
    return null;
  }
}

Future<bool> _requestRuntimePermission(AndroidPermissionType type) async {
  final permission = switch (type) {
    AndroidPermissionType.camera => Permission.camera,
    AndroidPermissionType.microphone => Permission.microphone,
    _ => null,
  };
  if (permission == null) {
    return false;
  }
  try {
    final status = await permission.request();
    if (status.isGranted || status.isLimited) {
      return true;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return false;
    }
    return true;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}
