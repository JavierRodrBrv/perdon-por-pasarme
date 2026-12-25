// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Perdón por pasarme';

  @override
  String get navControl => 'Control';

  @override
  String get navRules => 'Reglas';

  @override
  String get navGallery => 'Disculpas';

  @override
  String get homeGreeting => 'Vigilancia activa en Android';

  @override
  String homeMonitoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count apps vigiladas',
      one: '1 app vigilada',
      zero: 'Sin apps vigiladas',
    );
    return '$_temp0';
  }

  @override
  String homeLockedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bloqueadas',
      one: '1 bloqueada',
      zero: 'Ninguna bloqueada',
    );
    return '$_temp0';
  }

  @override
  String get homeApologiesThisMonth => 'Disculpas grabadas';

  @override
  String homeVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vídeos',
      one: '1 vídeo',
      zero: '0 vídeos',
    );
    return '$_temp0';
  }

  @override
  String get homeSupervisedApps => 'Apps supervisadas';

  @override
  String get homeEmptyTitle => 'Aún no has bloqueado ninguna app';

  @override
  String get homeEmptySubtitle =>
      'Elige qué aplicaciones quieres limitar, fija tus minutos y tus días de castigo.';

  @override
  String get homeAddFirstApp => 'Elegir aplicaciones';

  @override
  String get statusBlocked => 'Bloqueada';

  @override
  String get statusWarning => 'Casi al límite';

  @override
  String get statusOnTrack => 'Dentro del límite';

  @override
  String cardLimitPunishment(int minutes, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return 'Límite $minutes min · Castigo $_temp0';
  }

  @override
  String cardRemainingMinutes(int used, int limit) {
    return '$used / $limit min';
  }

  @override
  String get cardBlockedHint =>
      'Intentar abrirla activa la cámara de disculpa (10s)';

  @override
  String cardBlockedDuration(int days, int hours) {
    return 'Faltan ${days}d ${hours}h';
  }

  @override
  String cardBlockedHoursOnly(int hours, int minutes) {
    return 'Faltan ${hours}h ${minutes}m';
  }

  @override
  String get ruleEditorTitle => 'Configurar regla';

  @override
  String get ruleSelectApp => 'Seleccionar aplicación';

  @override
  String get ruleSearchApps => 'Buscar app instalada...';

  @override
  String get ruleDailyLimitLabel => 'Límite diario de uso';

  @override
  String ruleDailyLimitValue(int minutes) {
    return '$minutes min';
  }

  @override
  String get rulePunishmentDaysLabel => 'Días de castigo (bloqueo)';

  @override
  String rulePunishmentDaysValue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String get ruleMinOneDay => '1 día (mín.)';

  @override
  String get ruleExampleThreeDays => '3 días (ej.)';

  @override
  String get ruleExampleThirtyMin => '30 min (ej.)';

  @override
  String get ruleContractTitle => 'Contrato de bloqueo';

  @override
  String ruleContractBody(int minutes, String appName, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return 'Si superas $minutes minutos en $appName, quedará bloqueada durante $_temp0. Cada intento activará la cámara frontal 10 segundos para pedir perdón.';
  }

  @override
  String get ruleSaveAction => 'Guardar regla';

  @override
  String get ruleDeleteAction => 'Eliminar regla';

  @override
  String get ruleSimulateLockoutAction => 'Probar bloqueo y cámara (10s)';

  @override
  String get ruleLockedCannotDelete =>
      'Esta app está castigada. No puedes modificar ni eliminar la regla hasta que termine el bloqueo.';

  @override
  String get ruleUsedTodayLocked =>
      'Ya has usado esta app hoy. No puedes modificar ni eliminar la regla hasta las 00:00.';

  @override
  String lockoutHeaderBlocked(String appName) {
    return '$appName bloqueada';
  }

  @override
  String lockoutCannotAccess(String appName, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return 'No puedes acceder a $appName hasta dentro de $_temp0.';
  }

  @override
  String get lockoutRecLabel => 'REC';

  @override
  String get lockoutSavedLabel => 'GUARDADO';

  @override
  String get lockoutCameraActive => 'Cámara frontal activa';

  @override
  String lockoutApologyPrompt(String appName) {
    return 'Pide perdón por intentar abrir $appName.';
  }

  @override
  String get lockoutRecordingStatus => 'Grabando disculpa…';

  @override
  String get lockoutSavingStatus => 'Guardando disculpa…';

  @override
  String get lockoutDoneStatus => 'Disculpa guardada.';

  @override
  String get lockoutReturnAction => 'Volver a Perdón por pasarme';

  @override
  String get lockoutExitHomeAction => 'Salir al inicio';

  @override
  String get lockoutCameraUnavailable =>
      'Cámara no disponible en este dispositivo; grabando registro de recaída.';

  @override
  String get lockoutReplayBadge => 'TU ÚLTIMA DISCULPA';

  @override
  String lockoutReplayTitle(String appName) {
    return 'Ya pediste perdón por intentar abrir $appName.';
  }

  @override
  String get lockoutReplayWarning =>
      'Mira tu vídeo y reflexiona hasta que termine este castigo.';

  @override
  String get lockoutReplayAckAction => 'Entendido, acepto mi castigo';

  @override
  String get lockoutQuotaBadge => 'LÍMITE CUMPLIDO';

  @override
  String lockoutQuotaTitle(String appName) {
    return 'Has cumplido tu límite en $appName';
  }

  @override
  String lockoutQuotaBody(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return 'Esta aplicación queda bloqueada durante $_temp0. Si vuelves a abrirla, se activará la cámara automáticamente para que te grabes reflexionando y evitar volver a caer.';
  }

  @override
  String get lockoutQuotaAckAction => 'Entendido';

  @override
  String get galleryTitle => 'Mis disculpas';

  @override
  String get gallerySubtitle => 'Registro de recaídas';

  @override
  String get galleryEmptyTitle => 'Cero recaídas registradas';

  @override
  String get galleryEmptySubtitle =>
      'Cada vez que intentes abrir una app castigada, tu vídeo de 10 segundos aparecerá aquí.';

  @override
  String get galleryStatusSynced => 'Cloud';

  @override
  String get galleryStatusPending => 'Local';

  @override
  String get galleryVisibilityPrivate => 'Privado';

  @override
  String get galleryVisibilityPublic => 'Público';

  @override
  String get galleryRetrySync => 'Sincronizar pendientes';

  @override
  String get gallerySocialSoon => 'Red social próximamente';

  @override
  String get permissionsBannerTitle => 'Configura los permisos';

  @override
  String permissionsBannerSubtitle(int missing) {
    return 'Faltan $missing permisos para que los bloqueos funcionen siempre.';
  }

  @override
  String get permissionsSheetTitle => 'Permisos necesarios';

  @override
  String get permissionsUsageTitle => 'Acceso al tiempo de uso';

  @override
  String get permissionsUsageDesc =>
      'Mide tu tiempo real en cada app para activar el bloqueo cuando superes el límite.';

  @override
  String get permissionsAccessibilityTitle => 'Detección de apps bloqueadas';

  @override
  String get permissionsAccessibilityDesc =>
      'Detecta al instante si intentas abrir una app bloqueada aunque cierres esta aplicación.';

  @override
  String get permissionsOverlayTitle => 'Mostrar sobre otras apps';

  @override
  String get permissionsOverlayDesc =>
      'Permite abrir la pantalla de bloqueo y la cámara cuando intentas entrar en una app bloqueada.';

  @override
  String get permissionsBatteryTitle => 'Actividad en segundo plano';

  @override
  String get permissionsBatteryDesc =>
      'Permite que la app siga activa en segundo plano sin que el sistema la detenga.';

  @override
  String get permissionsCameraTitle => 'Cámara y micrófono';

  @override
  String get permissionsCameraDesc =>
      'Graba automáticamente el vídeo de disculpa de 10 segundos.';

  @override
  String get permissionsGranted => 'Activo';

  @override
  String get permissionsConfigure => 'Activar';

  @override
  String get permissionsRefresh => 'Comprobar de nuevo';

  @override
  String get preferencesTitle => 'Apariencia y sistema';

  @override
  String get themeSectionLabel => 'Tema Liquid Glass';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get themeHelper =>
      'Se sincroniza automáticamente con el modo claro u oscuro de tu móvil.';

  @override
  String get cloudSectionLabel => 'Sincronización en la nube';

  @override
  String get cloudConnected => 'Conectado a Firebase';

  @override
  String get cloudLocalOnly => 'Modo local (sin credenciales cloud)';

  @override
  String get genericError =>
      'Ha ocurrido un error inesperado. Inténtalo de nuevo.';

  @override
  String get closeAction => 'Cerrar';

  @override
  String get homeDisciplineLabel => 'En regla';

  @override
  String get homeSyncTooltip => 'Sincronizar uso';

  @override
  String get homeAddRuleTooltip => 'Añadir regla';

  @override
  String get ruleSelectAppHint => 'Toca para elegir una app instalada';

  @override
  String get ruleNoInstalledApps => 'No se encontraron apps instaladas';

  @override
  String get ruleDefaultAppPlaceholder => 'esta app';

  @override
  String get ruleSavedFeedback => 'Regla guardada y activa.';

  @override
  String get ruleDeletedFeedback => 'Regla eliminada.';

  @override
  String get ruleSelectAppRequired => 'Selecciona una aplicación primero.';

  @override
  String lockoutPillBlockedDays(String appName, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Faltan $days días',
      one: 'Falta 1 día',
    );
    return '$appName bloqueada · $_temp0';
  }

  @override
  String get lockoutPreparingStatus => 'Preparando cámara frontal…';

  @override
  String galleryDaysRemainingTag(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días restantes',
      one: '1 día restante',
    );
    return '$_temp0';
  }

  @override
  String get galleryVideoMissing =>
      'El archivo de vídeo ya no está en este dispositivo.';

  @override
  String gallerySyncSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count disculpas sincronizadas',
      one: '1 disculpa sincronizada',
      zero: 'Todo sincronizado',
    );
    return '$_temp0';
  }

  @override
  String get galleryPlayVideo => 'Reproducir disculpa';

  @override
  String get galleryShareAction => 'Compartir';

  @override
  String get galleryShareSheetTitle => 'Compartir disculpa';

  @override
  String get galleryShareAppsTitle => 'Compartir en otras apps';

  @override
  String get galleryShareAppsDesc =>
      'Envía el vídeo a WhatsApp, Instagram, Telegram y más.';

  @override
  String get galleryDownloadDeviceTitle => 'Descargar en el dispositivo';

  @override
  String get galleryDownloadDeviceDesc =>
      'Guarda una copia del vídeo en la galería de tu móvil.';

  @override
  String get galleryDownloadSuccess =>
      'Vídeo guardado en la galería del dispositivo.';

  @override
  String get galleryActionFailed =>
      'No se pudo completar la acción con este vídeo.';

  @override
  String get permissionsAllGranted => 'Todos los permisos activos';

  @override
  String get permissionsOpenShield => 'Permisos de la aplicación';

  @override
  String get permissionsXiaomiTitle => 'Inicio automático (Xiaomi)';

  @override
  String get permissionsXiaomiDesc =>
      'Activa Inicio automático para que MIUI no detenga el bloqueo al limpiar recientes.';

  @override
  String get updateCheckAction => 'Buscar actualizaciones';

  @override
  String get updateChecking => 'Comprobando actualizaciones…';

  @override
  String get updateUpToDate => 'Ya tienes la última versión instalada.';

  @override
  String get updateAvailableTitle => 'Nueva versión disponible';

  @override
  String updateVersionTransition(String current, String latest) {
    return 'v$current → v$latest';
  }

  @override
  String get updateReleaseNotesLabel => 'Novedades';

  @override
  String get updateDefaultNotes =>
      'Mejoras de rendimiento, estabilidad y correcciones.';

  @override
  String get updateDownloading => 'Descargando actualización…';

  @override
  String get updatePermissionNeeded =>
      'Activa «Instalar apps desconocidas» para Perdón por pasarme y vuelve a pulsar Instalar.';

  @override
  String get updateDownloadError =>
      'No se pudo descargar automáticamente. Puedes abrir la release en GitHub.';

  @override
  String get updateActionNow => 'Actualizar ahora';

  @override
  String get updateActionInstallAgain => 'Instalar actualización';

  @override
  String get updateActionOpenGithub => 'Abrir en GitHub';

  @override
  String get updateActionLater => 'Más tarde';
}
