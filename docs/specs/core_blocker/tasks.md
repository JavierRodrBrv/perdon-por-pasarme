# ✅ Checklist Técnico (Spec-Flow 2.0) — `core_blocker`

## Fase 0: Gobernanza, Regla Visual y Scaffold
- [x] Crear `.agents/rules/projects/perdon_por_pasarme_design_rules.md` (Porcelain Light + Obsidian Dark + Anti-AI)
- [x] Registrar proyecto en `GEMINI.md` raíz
- [x] Crear proyecto Flutter Android-only en `output/PerdonPorPasarme/`
- [x] Configurar `analysis_options.yaml` estricto, `.github/workflows/ci.yml` y `GEMINI.md` local
- [x] Redactar artefactos Spec-Flow 2.0 (`requirements.md`, `design.md`, `tasks.md`)

## Fase 1: Infraestructura, GitHub Público, Firebase y Vibora Control
- [x] Configurar dependencias en `pubspec.yaml` + `l10n.yaml` + archivos ARB (`app_es.arb`, `app_en.arb`)
- [x] Crear repositorio público `JavierRodrBrv/perdon-por-pasarme` en GitHub
- [x] Crear proyecto Firebase `perdon-por-pasarme-jrb` + Firestore + Auth Anónimo + reglas `firestore.rules` desplegadas
- [x] Sincronizar con **Vibora Control** (`npm run sync` en `angular-factory`)

## Fase 2: Capa Core & Domain (`CORE_AGENT`)
- [x] Implementar `Result`, `Failure`, `UseCase`, `LogSanitizer`
- [x] Implementar entidades inmutables (`MonitoredAppRule`, `InstalledApp`, `ApologyVideoRecord`, `AndroidPermissionsStatus`)
- [x] Implementar contratos de repositorios y UseCases (`<= 10 líneas`)

## Fase 3: Puente Nativo Android + Capa Data (`DATA_AGENT` + `DEVOPS_AGENT`)
- [x] Configurar `AndroidManifest.xml`, `blocker_accessibility_service_config.xml` y `build.gradle.kts` (`minSdk 26`)
- [x] Implementar `MainActivity.kt` (MethodChannel + EventChannel), `AppUsageHelper.kt`, `BlockerPreferences.kt`, `BlockerAccessibilityService.kt`, `MonitorForegroundService.kt` y `BootCompletedReceiver.kt`
- [x] Implementar DataSources locales y DataSources Firebase offline-first (`Auth`, `Firestore`, `Storage` con fallback Spark)
- [x] Implementar Repositorios y registro DI (`GetIt`)

## Fase 4: Capa Presentation Liquid Glass (`PRESENTATION_AGENT`)
- [x] Implementar Design System `Liquid Glass Minimal` (Porcelain Light, Obsidian Dark, `ThemeMode.system` + mini selector discreto)
- [x] Implementar `GoRouter` + shell con `FloatingGlassDock`
- [x] Implementar BLoCs puros (`AppRulesBloc`, `PermissionsBloc`, `ApologyRecorderBloc`, `ApologyGalleryBloc`)
- [x] Implementar pantallas: Control (Inicio), Selector de apps + Regla editable (30m / >=1d), Bloqueo + Cámara REC 10s, Galería de Disculpas y Preferencias

## Fase 5: QA, Emulador, README con Capturas y Sync Final (`QA_AGENT` + `DOCS_AGENT`)
- [x] Ejecutar `flutter analyze --fatal-infos --fatal-warnings` (0 issues)
- [x] Ejecutar suite de tests unitarios, BLoC y widget (`flutter test --coverage`, 84/84 tests, 88.13% global / 92.40% lógica)
- [x] Levantar emulador Android `Pixel_8_3`, instalar en dispositivo físico `2547f38c`, verificar flujos E2E y capturar 7 pantallas reales en `docs/screenshots/`
- [x] Compilar APK debug (`flutter build apk --debug`)
- [x] Redactar `README.md` completo con capturas de cada pantalla
- [x] Subir a GitHub público y ejecutar `npm run sync` final en `angular-factory`
