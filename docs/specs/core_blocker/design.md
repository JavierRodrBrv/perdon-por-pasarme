# 🏗️ Diseño de Arquitectura (Spec-Flow 2.0) — `core_blocker`

## 1. Diagrama de Flujo de Intercepción, Inmortalidad en Segundo Plano y Sincronización

### Capas de Blindaje Android (Anti-Kill + Intercepción Instantánea)
1. **Detección inmediata (`BlockerAccessibilityService`):** Escucha `TYPE_WINDOW_STATE_CHANGED` (~50 ms) incluso con la app cerrada. Si `now < lockedUntil`, ejecuta `GLOBAL_ACTION_HOME` y lanza `MainActivity` con `EXTRA_LOCKOUT_PACKAGE` + `EXTRA_LOCKED_UNTIL` (habilitado en segundo plano en Android 10–15 gracias al permiso `SYSTEM_ALERT_WINDOW`).
2. **Vigilancia continua (`MonitorForegroundService`):** Servicio `START_STICKY` con notificación discreta (`FOREGROUND_SERVICE_SPECIAL_USE`) que consulta `UsageStatsManager` periódicamente para activar el bloqueo en cuanto se supera el límite diario (ej. 30 min) incluso mientras la app está abierta.
3. **Supervivencia a reinicios (`BootCompletedReceiver`):** Restaura el servicio al arrancar el dispositivo (`RECEIVE_BOOT_COMPLETED` / `MY_PACKAGE_REPLACED`).
4. **Exención de batería + Watchdog:** Asistente guiado para `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` (contra Doze/OEMs) + watchdog periódico para revivir el servicio si el sistema lo suspende.
5. **Arranque automático de cámara 10s:** `MainActivity` inyecta el intent de bloqueo al canal `com.perdonporpasarme/blocker` (tanto en caliente por `EventChannel` como en arranque en frío por `getPendingLockout`), abriendo `LockoutApologyPage` y disparando `CameraController.startVideoRecording()` automáticamente durante 10 segundos.

```mermaid
sequenceDiagram
    participant U as Usuario (Android)
    participant A as BlockerAccessibilityService (Kotlin)
    participant B as AppUsageBridge (MethodChannel)
    participant F as LockoutApologyPage (Flutter)
    participant L as LocalDataSource (Hive + MP4)
    participant S as Supabase (Postgres + Storage)

    U->>A: Abre app bloqueada (ej. Instagram)
    A->>A: Comprueba SharedPreferences (lockedUntil > now)
    A->>F: Lanza MainActivity con Intent extra (lockout_package)
    F->>F: Muestra aviso "Faltan X días" + arranca Cámara Frontal 10s
    F->>L: Guarda apology.mp4 + metadatos (syncStatus: pending)
    F->>S: Sube MP4 a bucket apology-videos + INSERT apology_videos (visibility: private)
    S-->>L: Actualiza syncStatus: synced + remotePath
```

---

## 2. Capas Clean Architecture (`output/PerdonPorPasarme/lib/`)

### A. `core/` (Transversal)
- `domain/result.dart`: `sealed class Result<S, F extends Failure>` con `Success`, `Err` y `.fold()`.
- `error/failures.dart`, `exceptions.dart`, `error_mappers.dart`.
- `usecases/usecase.dart`: `abstract interface class UseCase<T, Params>`.
- `design_system/`: `app_colors.dart` (*Porcelain Light* & *Obsidian Dark*), `app_tokens.dart`, `app_theme.dart`, `liquid_glass_container.dart`, `floating_glass_dock.dart`, `theme_cubit.dart` (`ThemeMode.system` default + persistencia).
- `security/log_sanitizer.dart`.

### B. `features/permissions/`
- **Domain:** `AndroidPermissionsStatus` (inmutable), `PermissionsRepository`, `GetPermissionsStatusUseCase`, `RequestAndroidPermissionUseCase`.
- **Data:** `AndroidPlatformBridgeDataSource` (MethodChannel `com.perdonporpasarme/blocker`).
- **Presentation:** `PermissionsBloc` + `PermissionsSheet` / banner discreto.

### C. `features/app_rules/`
- **Domain:** `InstalledApp`, `MonitoredAppRule` (`packageName`, `appLabel`, `dailyLimitMinutes`, `punishmentDays`, `usedTodayMinutes`, `lockedUntil`, `status`), `AppRulesRepository`, UseCases (`GetMonitoredRulesUseCase`, `SaveAppRuleUseCase`, `DeleteAppRuleUseCase`, `SyncUsageAndLockoutsUseCase`, `GetInstalledAppsUseCase`).
- **Data:** `AppRulesLocalDataSource` (JSON/SharedPreferences sincronizado con Kotlin `BlockerPrefs`), `AppRulesSupabaseDataSource`, `AppRulesRepositoryImpl`.
- **Presentation:** `AppRulesBloc` (`<= 10 líneas` por handler), `HomeControlPage` (Slivers + Hero de disciplina), `RuleEditorPage` (sliders 5..240m y 1..30d), `AppPickerSheet`.

### D. `features/apology_recorder/` & `features/apology_gallery/`
- **Domain:** `ApologyVideoRecord` (`id`, `packageName`, `appLabel`, `localFilePath`, `remoteStoragePath`, `durationSeconds`, `daysRemainingAtAttempt`, `visibility`, `syncStatus`, `createdAt`), `ApologyRepository`, UseCases (`SaveApologyRecordUseCase`, `GetApologyRecordsUseCase`, `RetryApologySyncUseCase`).
- **Data:** `ApologyLocalDataSource` (archivos locales + metadatos), `ApologySupabaseDataSource` (Supabase Storage + PostgREST), `ApologyRepositoryImpl`.
- **Presentation:** `ApologyRecorderBloc`, `LockoutApologyPage` (aviso días restantes + cámara frontal auto-REC 10s + fallback elegante en emulador sin cámara real), `ApologyGalleryBloc`, `ApologyGalleryPage` (SliverGrid + reproductor + badge sync/privado).

---

## 3. Esquema Supabase (Social-Ready)

```sql
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  handle text unique,
  created_at timestamptz not null default now()
);

create table public.app_lock_rules (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  package_name text not null,
  app_label text not null,
  daily_limit_minutes int not null default 30 check (daily_limit_minutes >= 1),
  punishment_days int not null default 3 check (punishment_days >= 1),
  locked_until timestamptz,
  updated_at timestamptz not null default now(),
  unique (user_id, package_name)
);

create table public.apology_videos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  package_name text not null,
  app_label text not null,
  storage_path text not null,
  duration_seconds int not null default 10,
  days_remaining int not null default 1,
  visibility text not null default 'private' check (visibility in ('private', 'public')),
  created_at timestamptz not null default now()
);
```
- RLS activado en todas las tablas (`auth.uid() = user_id`, y lectura pública futura solo si `visibility = 'public'`).
- Bucket privado `apology-videos` con políticas por carpeta `auth.uid()/*`.
