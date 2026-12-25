# Perdón por pasarme

**Bloqueador estricto de aplicaciones en Android con cámara frontal de disculpa automática de 10 segundos, blindaje nativo anti-kill en Kotlin, estética *Liquid Glass Minimal* y sincronización offline-first con Firebase.**

Construida en **Flutter + Kotlin** bajo la arquitectura **AMG Flutter Software Factory v2.4** (Clean Architecture, BLoC puro, `GoRouter`, `GetIt`, localización ARB `es`/`en` y análisis estático estricto con 0 warnings).

---

## ¿Cómo funciona?

1. **Eliges las apps que quieres controlar** desde la lista real de aplicaciones instaladas en tu Android.
2. **Fijas tus propias reglas editables:**
   - **Límite diario de uso:** editable de `5` a `240 minutos` (por defecto `30 min`).
   - **Días de castigo (bloqueo):** mínimo `1 día`, editable hasta `30 días` (por defecto `3 días`).
3. **Bloqueo automático e inviolable:** al superar tu límite diario, la aplicación pasa a estado **Bloqueada** durante los días de castigo elegidos y no puede eliminarse la regla mientras dure el castigo.
4. **Cámara de disculpa automática (10 s):** si intentas volver a abrir una app castigada, el servicio nativo Android te expulsa al instante, te recuerda cuántos días faltan para recuperar el acceso y **arranca automáticamente la cámara frontal durante 10 segundos** para que pidas perdón por intentar saltarte tu propia promesa.
5. **Guardado dual (Local + Firebase Cloud):** el vídeo y el registro de recaída se guardan al instante en tu móvil (*offline-first*) y se sincronizan en segundo plano con **Firebase** (`Auth Anónimo` + `Cloud Firestore` + `Storage`), con el campo `visibility: 'private' | 'public'` ya diseñado para una futura red social de disculpas.

---

## Capturas de pantalla

### Control principal — *Porcelain Light* y *Obsidian Dark*
Estética óptica **Liquid Glass** sincronizada automáticamente con el tema de tu móvil (`ThemeMode.system`) y con un mini selector discreto (`Sistema / Claro / Oscuro`).

| Porcelain Light | Obsidian Dark |
| :---: | :---: |
| ![Control en modo Porcelain Light](docs/screenshots/01_control_porcelain_light.png) | ![Control en modo Obsidian Dark](docs/screenshots/02_control_obsidian_dark.png) |

### Reglas editables y cámara de disculpa automática (10 s)

| Configurador de regla (30 min / 3 días) | Intercepción y cámara auto-REC (10 s) |
| :---: | :---: |
| ![Configurador de regla editable](docs/screenshots/03_rule_editor.png) | ![Pantalla de bloqueo y cámara grabando 10s](docs/screenshots/04_lockout_camera_rec.png) |

### Galería de disculpas, preferencias y blindaje Anti-Kill

| Galería de disculpas (`Cloud` / `Privado`) | Mini selector de tema y Firebase | Blindaje Android Anti-Kill |
| :---: | :---: | :---: |
| ![Galería de disculpas](docs/screenshots/05_apology_gallery.png) | ![Preferencias Liquid Glass](docs/screenshots/06_preferences_sheet.png) | ![Asistente de permisos Anti-Kill](docs/screenshots/07_permissions_shield.png) |

---

## Blindaje nativo Android en segundo plano (Anti-Kill)

Para evitar que Android suspenda el bloqueador o que el usuario pueda saltarse el castigo, la capa nativa en Kotlin (`android/app/src/main/kotlin/com/perdonporpasarme/perdon_por_pasarme/`) implementa cuatro defensas coordinadas:

- **`BlockerAccessibilityService.kt`:** escucha `TYPE_WINDOW_STATE_CHANGED` en tiempo real (~50 ms) incluso si Flutter fue cerrado de recientes. Si `now < lockedUntil`, ejecuta `GLOBAL_ACTION_HOME` y lanza `MainActivity` con `EXTRA_LOCKOUT_PACKAGE` y `EXTRA_LOCKED_UNTIL` (respaldado por `SYSTEM_ALERT_WINDOW` para superar las restricciones de Background Activity Launch en Android 10–15).
- **`MonitorForegroundService.kt`:** servicio `START_STICKY` (`FOREGROUND_SERVICE_SPECIAL_USE`) con notificación persistente discreta que audita `UsageStatsManager` cada 15 segundos para activar el castigo en cuanto se alcanza el límite diario e incluye reinicio automático vía `AlarmManager` en `onTaskRemoved`.
- **`BootCompletedReceiver.kt`:** restaura automáticamente el servicio tras reinicios del teléfono (`BOOT_COMPLETED`, `LOCKED_BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`).
- **Exención de optimización de batería (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`):** asistente guiado en pantalla para evitar cierres agresivos de Doze / fabricantes (Xiaomi, Samsung, Pixel).

---

## Arquitectura y calidad técnica

```text
lib/
├── app/                   # DI (GetIt), GoRouter (StatefulShellRoute), App shell
├── core/
│   ├── config/            # AppConfig (Firebase collections & constantes)
│   ├── design_system/     # Liquid Glass Minimal (Porcelain Light / Obsidian Dark, ThemeCubit)
│   ├── domain/            # Result<S, F> sellado e inmutable
│   ├── error/             # Failures, Exceptions y ErrorMapper sanitizado
│   ├── security/          # LogSanitizer (redacción de tokens y PII)
│   └── usecases/          # Contrato UseCase<T, Params> (<= 10 líneas)
├── l10n/                  # ARB español / inglés (Zero-Hardcode Policy)
└── features/
    ├── permissions/       # Puente MethodChannel + wizard Anti-Kill + Preferencias
    ├── app_rules/         # Selector de apps, reglas editables, uso real y lockouts
    ├── apology_recorder/  # Visor confesional + auto-REC 10s + sync offline-first Firebase
    └── apology_gallery/   # Galería en SliverGrid, reproductor local y reintento cloud
```

### Estándares verificados
- **Análisis estático:** `flutter analyze --fatal-infos --fatal-warnings` -> **0 issues** (`strict-casts`, `strict-inference`, `strict-raw-types`).
- **Suite de tests:** **89 / 89 tests en verde** (unitarios, repositorios/datasources, `bloc_test`, actualizador OTA y widget tests en Porcelain Light y Obsidian Dark).
- **Cobertura (`coverage/lcov.info`):** **88,13% global** (**92,40%** en lógica, dominio, datos y BLoCs).
- **Seguridad cloud:** reglas `firestore.rules` validadas y desplegadas en el proyecto Firebase **`perdon-por-pasarme-jrb`** con aislamiento por usuario (`request.auth.uid`) y modelo `visibility` (`private` por defecto, `public` listo para futura red social).
- **CI:** workflow automatizado en [`.github/workflows/ci.yml`](.github/workflows/ci.yml).

---

## Puesta en marcha local (Android)

### Requisitos
- Flutter SDK estable (`>= 3.24`) y Android SDK (`minSdk 26`, `compileSdk 35+`).
- Dispositivo físico Android o emulador AVD.

### Instalación y ejecución

```bash
flutter pub get
flutter gen-l10n
flutter run
```

### Validación y compilación

```bash
# Análisis estático estricto
flutter analyze --fatal-infos --fatal-warnings

# Tests con reporte de cobertura LCOV
flutter test --coverage

# Compilar APK de pruebas para Android
flutter build apk --debug
```

---

## Instalación por APK (Android 8.0 – Android 16)

1. Descarga **`PerdonPorPasarme-v1.0.0.apk`** desde la sección [Releases](https://github.com/JavierRodrBrv/perdon-por-pasarme/releases/latest).
2. **Si usas Android 15 o 16 y Google Play Protect bloquea la instalación:**
   - Este aviso aparece porque la app declara el permiso de **Accesibilidad** (necesario para detectar y bloquear en tiempo real las apps castigadas) y se instala fuera de Play Store.
   - Abre **Google Play Store → foto de perfil → Play Protect → ⚙ Ajustes** y desactiva temporalmente **«Analizar las apps con Play Protect»** solo durante la instalación; después puedes volver a activarlo.
3. **Permisos dentro de la app:** concede **Acceso al tiempo de uso**, **Detección de apps bloqueadas (Accesibilidad)**, **Mostrar sobre otras apps**, **Actividad en segundo plano** y **Cámara/Micrófono**.
   - Si en Android 13–16 Accesibilidad aparece como *«Ajuste restringido»*, entra en **Ajustes → Aplicaciones → Perdón por pasarme → menú `⋮` (arriba derecha) → «Permitir ajustes restringidos»**.
4. **Actualizaciones futuras:** a partir de `v1.0.0`, la app avisa automáticamente cuando haya una nueva versión y la descarga e instala sin tener que volver a GitHub.
