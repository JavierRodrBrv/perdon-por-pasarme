# 📋 Requisitos (Spec-Flow 2.0 / EARS) — `core_blocker`

## 1. Propósito del Sistema
**Perdón por pasarme** es una aplicación Android escrita en Flutter + Kotlin nativo que permite al usuario imponerse límites estrictos sobre apps de terceros, bloquearlas durante un periodo de castigo editable cuando excede su límite, y grabar automáticamente un vídeo de disculpa de 10 segundos con la cámara frontal cada vez que intenta saltarse su propio bloqueo.

---

## 2. Requisitos Funcionales (Notación EARS)

### RF-01: Permisos Nativos de Android
- **WHILE** alguno de los permisos requeridos en Android (`PACKAGE_USAGE_STATS`, `AccessibilityService`, `SYSTEM_ALERT_WINDOW`, `CAMERA`, `RECORD_AUDIO`) no esté concedido, **THE SYSTEM SHALL** mostrar un asistente guiado claro indicando qué permiso falta y abrir la pantalla exacta de Ajustes del sistema para activarlo.

### RF-02: Selección de Apps y Reglas Editables
- **WHEN** el usuario selecciona una aplicación instalada en Android, **THE SYSTEM SHALL** permitir configurar su **límite diario de uso en minutos** (valor por defecto: `30 min`, rango editable `5..240 min`) y sus **días de castigo** (mínimo `1 día`, valor por defecto: `3 días`, rango editable `1..30 días`).
- **WHEN** el usuario modifica el límite de minutos o los días de castigo de una app no bloqueada, **THE SYSTEM SHALL** persistir la regla localmente y actualizar la configuración del servicio nativo inmediatamente.

### RF-03: Vigilancia y Activación del Castigo
- **WHEN** el tiempo de uso acumulado en el día actual para una app supervisada alcance o supere `dailyLimitMinutes`, **THE SYSTEM SHALL** transicionar la app al estado `LOCKED` calculando `lockedUntil = now + punishmentDays`.
- **WHILE** `now < lockedUntil`, **THE SYSTEM SHALL** impedir el acceso a dicha app bloqueada en cualquier intento de apertura.

### RF-04: Intercepción y Cámara de Disculpa Automática (10s)
- **WHEN** el usuario intente abrir una app cuyo estado sea `LOCKED` (`now < lockedUntil`), **THE SYSTEM SHALL** interceptar el evento desde `AccessibilityService` y abrir de inmediato la pantalla confesional (`LockoutApologyPage`).
- **WHEN** `LockoutApologyPage` se abra tras una intercepción, **THE SYSTEM SHALL** mostrar visiblemente el nombre de la app bloqueada y cuántos días/horas faltan para desbloquearla, e iniciar automáticamente la grabación de vídeo + audio con la cámara frontal durante **10 segundos** con cuenta atrás tabular (`00:10` -> `00:00`) y mensaje invitando al usuario a pedir perdón.

### RF-05: Almacenamiento Dual (Local Offline-First + Cloud Firebase)
- **WHEN** finalice la grabación automática de 10 segundos, **THE SYSTEM SHALL** guardar el archivo `.mp4` y sus metadatos en almacenamiento local del dispositivo de forma inmediata (offline-first).
- **WHEN** exista conexión a red y configuración de Firebase activa (`perdon-por-pasarme-jrb`), **THE SYSTEM SHALL** autenticar de forma anónima, intentar subir el vídeo a Firebase Storage (`apology_videos/{uid}/{id}.mp4`, con fallback graceful en plan Spark) y registrar el evento en Cloud Firestore (`apology_videos/{id}`) con `visibility = 'private'` (esquema preparado para futura red social con opción `'public'`).
- **IF** la subida a la nube falla o no hay conexión, **THE SYSTEM SHALL** marcar el registro como `pendingSync` y permitir reintento automático o manual sin perder el vídeo local.

### RF-06: Galería de Disculpas y Tema Adaptativo Liquid Glass
- **THE SYSTEM SHALL** listar en `ApologyGalleryPage` (mediante `CustomScrollView` + `Slivers`) todas las disculpas grabadas con reproductor local, fecha, app, estado de sincronización y visibilidad.
- **THE SYSTEM SHALL** implementar el Design System *Liquid Glass Minimal* en modos **Porcelain Light** y **Obsidian Dark**, sincronizado por defecto con el modo del dispositivo (`ThemeMode.system`) y con un mini selector discreto (`Sistema / Claro / Oscuro`) accesible sin interferir con el flujo principal.

---

## 3. Requisitos No Funcionales (AMG v2.4)
- **RNF-01 (Zero-Hardcode):** 100% de textos visibles vía `AppLocalizations` (`lib/l10n/`), colores y espaciados vía `AppColors` / `AppTokens`.
- **RNF-02 (Calidad Estática y Cobertura):** `flutter analyze --fatal-infos --fatal-warnings` con 0 incidencias; cobertura de tests `>= 85%`.
- **RNF-03 (Seguridad):** Cero secretos privados hardcodeados; aislamiento de datos en Cloud Firestore mediante `firestore.rules` validadas (`request.auth.uid`) y logs sanitizados con `LogSanitizer`.
- **RNF-04 (Observabilidad y Sync):** Repositorio público en GitHub con `README.md` + capturas en `docs/screenshots/` y sincronizado con **Vibora Control** (`angular-factory`).
