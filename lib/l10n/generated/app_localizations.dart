import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In es, this message translates to:
  /// **'Perdón por pasarme'**
  String get appTitle;

  /// No description provided for @navControl.
  ///
  /// In es, this message translates to:
  /// **'Control'**
  String get navControl;

  /// No description provided for @navRules.
  ///
  /// In es, this message translates to:
  /// **'Reglas'**
  String get navRules;

  /// No description provided for @navGallery.
  ///
  /// In es, this message translates to:
  /// **'Disculpas'**
  String get navGallery;

  /// No description provided for @homeGreeting.
  ///
  /// In es, this message translates to:
  /// **'Vigilancia activa en Android'**
  String get homeGreeting;

  /// No description provided for @homeMonitoredCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Sin apps vigiladas} =1{1 app vigilada} other{{count} apps vigiladas}}'**
  String homeMonitoredCount(int count);

  /// No description provided for @homeLockedCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Ninguna bloqueada} =1{1 bloqueada} other{{count} bloqueadas}}'**
  String homeLockedCount(int count);

  /// No description provided for @homeApologiesThisMonth.
  ///
  /// In es, this message translates to:
  /// **'Disculpas grabadas'**
  String get homeApologiesThisMonth;

  /// No description provided for @homeVideosCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{0 vídeos} =1{1 vídeo} other{{count} vídeos}}'**
  String homeVideosCount(int count);

  /// No description provided for @homeSupervisedApps.
  ///
  /// In es, this message translates to:
  /// **'Apps supervisadas'**
  String get homeSupervisedApps;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no has bloqueado ninguna app'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Elige qué aplicaciones quieres limitar, fija tus minutos y tus días de castigo.'**
  String get homeEmptySubtitle;

  /// No description provided for @homeAddFirstApp.
  ///
  /// In es, this message translates to:
  /// **'Elegir aplicaciones'**
  String get homeAddFirstApp;

  /// No description provided for @statusBlocked.
  ///
  /// In es, this message translates to:
  /// **'Bloqueada'**
  String get statusBlocked;

  /// No description provided for @statusWarning.
  ///
  /// In es, this message translates to:
  /// **'Casi al límite'**
  String get statusWarning;

  /// No description provided for @statusOnTrack.
  ///
  /// In es, this message translates to:
  /// **'Dentro del límite'**
  String get statusOnTrack;

  /// No description provided for @cardLimitPunishment.
  ///
  /// In es, this message translates to:
  /// **'Límite {minutes} min · Castigo {days, plural, =1{1 día} other{{days} días}}'**
  String cardLimitPunishment(int minutes, int days);

  /// No description provided for @cardRemainingMinutes.
  ///
  /// In es, this message translates to:
  /// **'{used} / {limit} min'**
  String cardRemainingMinutes(int used, int limit);

  /// No description provided for @cardBlockedHint.
  ///
  /// In es, this message translates to:
  /// **'Intentar abrirla activa la cámara de disculpa (10s)'**
  String get cardBlockedHint;

  /// No description provided for @cardBlockedDuration.
  ///
  /// In es, this message translates to:
  /// **'Faltan {days}d {hours}h'**
  String cardBlockedDuration(int days, int hours);

  /// No description provided for @cardBlockedHoursOnly.
  ///
  /// In es, this message translates to:
  /// **'Faltan {hours}h {minutes}m'**
  String cardBlockedHoursOnly(int hours, int minutes);

  /// No description provided for @ruleEditorTitle.
  ///
  /// In es, this message translates to:
  /// **'Configurar regla'**
  String get ruleEditorTitle;

  /// No description provided for @ruleSelectApp.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar aplicación'**
  String get ruleSelectApp;

  /// No description provided for @ruleSearchApps.
  ///
  /// In es, this message translates to:
  /// **'Buscar app instalada...'**
  String get ruleSearchApps;

  /// No description provided for @ruleDailyLimitLabel.
  ///
  /// In es, this message translates to:
  /// **'Límite diario de uso'**
  String get ruleDailyLimitLabel;

  /// No description provided for @ruleDailyLimitValue.
  ///
  /// In es, this message translates to:
  /// **'{minutes} min'**
  String ruleDailyLimitValue(int minutes);

  /// No description provided for @rulePunishmentDaysLabel.
  ///
  /// In es, this message translates to:
  /// **'Días de castigo (bloqueo)'**
  String get rulePunishmentDaysLabel;

  /// No description provided for @rulePunishmentDaysValue.
  ///
  /// In es, this message translates to:
  /// **'{days, plural, =1{1 día} other{{days} días}}'**
  String rulePunishmentDaysValue(int days);

  /// No description provided for @ruleMinOneDay.
  ///
  /// In es, this message translates to:
  /// **'1 día (mín.)'**
  String get ruleMinOneDay;

  /// No description provided for @ruleExampleThreeDays.
  ///
  /// In es, this message translates to:
  /// **'3 días (ej.)'**
  String get ruleExampleThreeDays;

  /// No description provided for @ruleExampleThirtyMin.
  ///
  /// In es, this message translates to:
  /// **'30 min (ej.)'**
  String get ruleExampleThirtyMin;

  /// No description provided for @ruleContractTitle.
  ///
  /// In es, this message translates to:
  /// **'Contrato de bloqueo'**
  String get ruleContractTitle;

  /// No description provided for @ruleContractBody.
  ///
  /// In es, this message translates to:
  /// **'Si superas {minutes} minutos en {appName}, quedará bloqueada durante {days, plural, =1{1 día} other{{days} días}}. Cada intento activará la cámara frontal 10 segundos para pedir perdón.'**
  String ruleContractBody(int minutes, String appName, int days);

  /// No description provided for @ruleSaveAction.
  ///
  /// In es, this message translates to:
  /// **'Guardar regla'**
  String get ruleSaveAction;

  /// No description provided for @ruleDeleteAction.
  ///
  /// In es, this message translates to:
  /// **'Eliminar regla'**
  String get ruleDeleteAction;

  /// No description provided for @ruleSimulateLockoutAction.
  ///
  /// In es, this message translates to:
  /// **'Probar bloqueo y cámara (10s)'**
  String get ruleSimulateLockoutAction;

  /// No description provided for @ruleLockedCannotDelete.
  ///
  /// In es, this message translates to:
  /// **'Esta app está castigada. No puedes modificar ni eliminar la regla hasta que termine el bloqueo.'**
  String get ruleLockedCannotDelete;

  /// No description provided for @ruleUsedTodayLocked.
  ///
  /// In es, this message translates to:
  /// **'Ya has usado esta app hoy. No puedes modificar ni eliminar la regla hasta las 00:00.'**
  String get ruleUsedTodayLocked;

  /// No description provided for @lockoutHeaderBlocked.
  ///
  /// In es, this message translates to:
  /// **'{appName} bloqueada'**
  String lockoutHeaderBlocked(String appName);

  /// No description provided for @lockoutCannotAccess.
  ///
  /// In es, this message translates to:
  /// **'No puedes acceder a {appName} hasta dentro de {days, plural, =1{1 día} other{{days} días}}.'**
  String lockoutCannotAccess(String appName, int days);

  /// No description provided for @lockoutRecLabel.
  ///
  /// In es, this message translates to:
  /// **'REC'**
  String get lockoutRecLabel;

  /// No description provided for @lockoutSavedLabel.
  ///
  /// In es, this message translates to:
  /// **'GUARDADO'**
  String get lockoutSavedLabel;

  /// No description provided for @lockoutCameraActive.
  ///
  /// In es, this message translates to:
  /// **'Cámara frontal activa'**
  String get lockoutCameraActive;

  /// No description provided for @lockoutApologyPrompt.
  ///
  /// In es, this message translates to:
  /// **'Pide perdón por intentar abrir {appName}.'**
  String lockoutApologyPrompt(String appName);

  /// No description provided for @lockoutRecordingStatus.
  ///
  /// In es, this message translates to:
  /// **'Grabando disculpa…'**
  String get lockoutRecordingStatus;

  /// No description provided for @lockoutSavingStatus.
  ///
  /// In es, this message translates to:
  /// **'Guardando disculpa…'**
  String get lockoutSavingStatus;

  /// No description provided for @lockoutDoneStatus.
  ///
  /// In es, this message translates to:
  /// **'Disculpa guardada.'**
  String get lockoutDoneStatus;

  /// No description provided for @lockoutReturnAction.
  ///
  /// In es, this message translates to:
  /// **'Volver a Perdón por pasarme'**
  String get lockoutReturnAction;

  /// No description provided for @lockoutExitHomeAction.
  ///
  /// In es, this message translates to:
  /// **'Salir al inicio'**
  String get lockoutExitHomeAction;

  /// No description provided for @lockoutCameraUnavailable.
  ///
  /// In es, this message translates to:
  /// **'Cámara no disponible en este dispositivo; grabando registro de recaída.'**
  String get lockoutCameraUnavailable;

  /// No description provided for @lockoutReplayBadge.
  ///
  /// In es, this message translates to:
  /// **'TU ÚLTIMA DISCULPA'**
  String get lockoutReplayBadge;

  /// No description provided for @lockoutReplayTitle.
  ///
  /// In es, this message translates to:
  /// **'Ya pediste perdón por intentar abrir {appName}.'**
  String lockoutReplayTitle(String appName);

  /// No description provided for @lockoutReplayWarning.
  ///
  /// In es, this message translates to:
  /// **'Mira tu vídeo y reflexiona hasta que termine este castigo.'**
  String get lockoutReplayWarning;

  /// No description provided for @lockoutReplayAckAction.
  ///
  /// In es, this message translates to:
  /// **'Entendido, acepto mi castigo'**
  String get lockoutReplayAckAction;

  /// No description provided for @lockoutQuotaBadge.
  ///
  /// In es, this message translates to:
  /// **'LÍMITE CUMPLIDO'**
  String get lockoutQuotaBadge;

  /// No description provided for @lockoutQuotaTitle.
  ///
  /// In es, this message translates to:
  /// **'Has cumplido tu límite en {appName}'**
  String lockoutQuotaTitle(String appName);

  /// No description provided for @lockoutQuotaBody.
  ///
  /// In es, this message translates to:
  /// **'Esta aplicación queda bloqueada durante {days, plural, =1{1 día} other{{days} días}}. Si vuelves a abrirla, se activará la cámara automáticamente para que te grabes reflexionando y evitar volver a caer.'**
  String lockoutQuotaBody(int days);

  /// No description provided for @lockoutQuotaAckAction.
  ///
  /// In es, this message translates to:
  /// **'Entendido'**
  String get lockoutQuotaAckAction;

  /// No description provided for @galleryTitle.
  ///
  /// In es, this message translates to:
  /// **'Mis disculpas'**
  String get galleryTitle;

  /// No description provided for @gallerySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Registro de recaídas'**
  String get gallerySubtitle;

  /// No description provided for @galleryEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Cero recaídas registradas'**
  String get galleryEmptyTitle;

  /// No description provided for @galleryEmptySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Cada vez que intentes abrir una app castigada, tu vídeo de 10 segundos aparecerá aquí.'**
  String get galleryEmptySubtitle;

  /// No description provided for @galleryStatusSynced.
  ///
  /// In es, this message translates to:
  /// **'Cloud'**
  String get galleryStatusSynced;

  /// No description provided for @galleryStatusPending.
  ///
  /// In es, this message translates to:
  /// **'Local'**
  String get galleryStatusPending;

  /// No description provided for @galleryVisibilityPrivate.
  ///
  /// In es, this message translates to:
  /// **'Privado'**
  String get galleryVisibilityPrivate;

  /// No description provided for @galleryVisibilityPublic.
  ///
  /// In es, this message translates to:
  /// **'Público'**
  String get galleryVisibilityPublic;

  /// No description provided for @galleryRetrySync.
  ///
  /// In es, this message translates to:
  /// **'Sincronizar pendientes'**
  String get galleryRetrySync;

  /// No description provided for @gallerySocialSoon.
  ///
  /// In es, this message translates to:
  /// **'Red social próximamente'**
  String get gallerySocialSoon;

  /// No description provided for @permissionsBannerTitle.
  ///
  /// In es, this message translates to:
  /// **'Configura los permisos'**
  String get permissionsBannerTitle;

  /// No description provided for @permissionsBannerSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Faltan {missing} permisos para que los bloqueos funcionen siempre.'**
  String permissionsBannerSubtitle(int missing);

  /// No description provided for @permissionsSheetTitle.
  ///
  /// In es, this message translates to:
  /// **'Permisos necesarios'**
  String get permissionsSheetTitle;

  /// No description provided for @permissionsUsageTitle.
  ///
  /// In es, this message translates to:
  /// **'Acceso al tiempo de uso'**
  String get permissionsUsageTitle;

  /// No description provided for @permissionsUsageDesc.
  ///
  /// In es, this message translates to:
  /// **'Mide tu tiempo real en cada app para activar el bloqueo cuando superes el límite.'**
  String get permissionsUsageDesc;

  /// No description provided for @permissionsAccessibilityTitle.
  ///
  /// In es, this message translates to:
  /// **'Detección de apps bloqueadas'**
  String get permissionsAccessibilityTitle;

  /// No description provided for @permissionsAccessibilityDesc.
  ///
  /// In es, this message translates to:
  /// **'Detecta al instante si intentas abrir una app bloqueada aunque cierres esta aplicación.'**
  String get permissionsAccessibilityDesc;

  /// No description provided for @permissionsOverlayTitle.
  ///
  /// In es, this message translates to:
  /// **'Mostrar sobre otras apps'**
  String get permissionsOverlayTitle;

  /// No description provided for @permissionsOverlayDesc.
  ///
  /// In es, this message translates to:
  /// **'Permite abrir la pantalla de bloqueo y la cámara cuando intentas entrar en una app bloqueada.'**
  String get permissionsOverlayDesc;

  /// No description provided for @permissionsBatteryTitle.
  ///
  /// In es, this message translates to:
  /// **'Actividad en segundo plano'**
  String get permissionsBatteryTitle;

  /// No description provided for @permissionsBatteryDesc.
  ///
  /// In es, this message translates to:
  /// **'Permite que la app siga activa en segundo plano sin que el sistema la detenga.'**
  String get permissionsBatteryDesc;

  /// No description provided for @permissionsCameraTitle.
  ///
  /// In es, this message translates to:
  /// **'Cámara y micrófono'**
  String get permissionsCameraTitle;

  /// No description provided for @permissionsCameraDesc.
  ///
  /// In es, this message translates to:
  /// **'Graba automáticamente el vídeo de disculpa de 10 segundos.'**
  String get permissionsCameraDesc;

  /// No description provided for @permissionsGranted.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get permissionsGranted;

  /// No description provided for @permissionsConfigure.
  ///
  /// In es, this message translates to:
  /// **'Activar'**
  String get permissionsConfigure;

  /// No description provided for @permissionsRefresh.
  ///
  /// In es, this message translates to:
  /// **'Comprobar de nuevo'**
  String get permissionsRefresh;

  /// No description provided for @preferencesTitle.
  ///
  /// In es, this message translates to:
  /// **'Apariencia y sistema'**
  String get preferencesTitle;

  /// No description provided for @themeSectionLabel.
  ///
  /// In es, this message translates to:
  /// **'Tema Liquid Glass'**
  String get themeSectionLabel;

  /// No description provided for @themeSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get themeDark;

  /// No description provided for @themeHelper.
  ///
  /// In es, this message translates to:
  /// **'Se sincroniza automáticamente con el modo claro u oscuro de tu móvil.'**
  String get themeHelper;

  /// No description provided for @cloudSectionLabel.
  ///
  /// In es, this message translates to:
  /// **'Sincronización en la nube'**
  String get cloudSectionLabel;

  /// No description provided for @cloudConnected.
  ///
  /// In es, this message translates to:
  /// **'Conectado a Firebase'**
  String get cloudConnected;

  /// No description provided for @cloudLocalOnly.
  ///
  /// In es, this message translates to:
  /// **'Modo local (sin credenciales cloud)'**
  String get cloudLocalOnly;

  /// No description provided for @genericError.
  ///
  /// In es, this message translates to:
  /// **'Ha ocurrido un error inesperado. Inténtalo de nuevo.'**
  String get genericError;

  /// No description provided for @closeAction.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get closeAction;

  /// No description provided for @homeDisciplineLabel.
  ///
  /// In es, this message translates to:
  /// **'En regla'**
  String get homeDisciplineLabel;

  /// No description provided for @homeSyncTooltip.
  ///
  /// In es, this message translates to:
  /// **'Sincronizar uso'**
  String get homeSyncTooltip;

  /// No description provided for @homeAddRuleTooltip.
  ///
  /// In es, this message translates to:
  /// **'Añadir regla'**
  String get homeAddRuleTooltip;

  /// No description provided for @ruleSelectAppHint.
  ///
  /// In es, this message translates to:
  /// **'Toca para elegir una app instalada'**
  String get ruleSelectAppHint;

  /// No description provided for @ruleNoInstalledApps.
  ///
  /// In es, this message translates to:
  /// **'No se encontraron apps instaladas'**
  String get ruleNoInstalledApps;

  /// No description provided for @ruleDefaultAppPlaceholder.
  ///
  /// In es, this message translates to:
  /// **'esta app'**
  String get ruleDefaultAppPlaceholder;

  /// No description provided for @ruleSavedFeedback.
  ///
  /// In es, this message translates to:
  /// **'Regla guardada y activa.'**
  String get ruleSavedFeedback;

  /// No description provided for @ruleDeletedFeedback.
  ///
  /// In es, this message translates to:
  /// **'Regla eliminada.'**
  String get ruleDeletedFeedback;

  /// No description provided for @ruleSelectAppRequired.
  ///
  /// In es, this message translates to:
  /// **'Selecciona una aplicación primero.'**
  String get ruleSelectAppRequired;

  /// No description provided for @lockoutPillBlockedDays.
  ///
  /// In es, this message translates to:
  /// **'{appName} bloqueada · {days, plural, =1{Falta 1 día} other{Faltan {days} días}}'**
  String lockoutPillBlockedDays(String appName, int days);

  /// No description provided for @lockoutPreparingStatus.
  ///
  /// In es, this message translates to:
  /// **'Preparando cámara frontal…'**
  String get lockoutPreparingStatus;

  /// No description provided for @galleryDaysRemainingTag.
  ///
  /// In es, this message translates to:
  /// **'{days, plural, =1{1 día restante} other{{days} días restantes}}'**
  String galleryDaysRemainingTag(int days);

  /// No description provided for @galleryVideoMissing.
  ///
  /// In es, this message translates to:
  /// **'El archivo de vídeo ya no está en este dispositivo.'**
  String get galleryVideoMissing;

  /// No description provided for @gallerySyncSuccess.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Todo sincronizado} =1{1 disculpa sincronizada} other{{count} disculpas sincronizadas}}'**
  String gallerySyncSuccess(int count);

  /// No description provided for @galleryPlayVideo.
  ///
  /// In es, this message translates to:
  /// **'Reproducir disculpa'**
  String get galleryPlayVideo;

  /// No description provided for @galleryShareAction.
  ///
  /// In es, this message translates to:
  /// **'Compartir'**
  String get galleryShareAction;

  /// No description provided for @galleryShareSheetTitle.
  ///
  /// In es, this message translates to:
  /// **'Compartir disculpa'**
  String get galleryShareSheetTitle;

  /// No description provided for @galleryShareAppsTitle.
  ///
  /// In es, this message translates to:
  /// **'Compartir en otras apps'**
  String get galleryShareAppsTitle;

  /// No description provided for @galleryShareAppsDesc.
  ///
  /// In es, this message translates to:
  /// **'Envía el vídeo a WhatsApp, Instagram, Telegram y más.'**
  String get galleryShareAppsDesc;

  /// No description provided for @galleryDownloadDeviceTitle.
  ///
  /// In es, this message translates to:
  /// **'Descargar en el dispositivo'**
  String get galleryDownloadDeviceTitle;

  /// No description provided for @galleryDownloadDeviceDesc.
  ///
  /// In es, this message translates to:
  /// **'Guarda una copia del vídeo en la galería de tu móvil.'**
  String get galleryDownloadDeviceDesc;

  /// No description provided for @galleryDownloadSuccess.
  ///
  /// In es, this message translates to:
  /// **'Vídeo guardado en la galería del dispositivo.'**
  String get galleryDownloadSuccess;

  /// No description provided for @galleryActionFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo completar la acción con este vídeo.'**
  String get galleryActionFailed;

  /// No description provided for @permissionsAllGranted.
  ///
  /// In es, this message translates to:
  /// **'Todos los permisos activos'**
  String get permissionsAllGranted;

  /// No description provided for @permissionsOpenShield.
  ///
  /// In es, this message translates to:
  /// **'Permisos de la aplicación'**
  String get permissionsOpenShield;

  /// No description provided for @permissionsXiaomiTitle.
  ///
  /// In es, this message translates to:
  /// **'Inicio automático (Xiaomi)'**
  String get permissionsXiaomiTitle;

  /// No description provided for @permissionsXiaomiDesc.
  ///
  /// In es, this message translates to:
  /// **'Activa Inicio automático para que MIUI no detenga el bloqueo al limpiar recientes.'**
  String get permissionsXiaomiDesc;

  /// No description provided for @updateCheckAction.
  ///
  /// In es, this message translates to:
  /// **'Buscar actualizaciones'**
  String get updateCheckAction;

  /// No description provided for @updateChecking.
  ///
  /// In es, this message translates to:
  /// **'Comprobando actualizaciones…'**
  String get updateChecking;

  /// No description provided for @updateUpToDate.
  ///
  /// In es, this message translates to:
  /// **'Ya tienes la última versión instalada.'**
  String get updateUpToDate;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In es, this message translates to:
  /// **'Nueva versión disponible'**
  String get updateAvailableTitle;

  /// No description provided for @updateVersionTransition.
  ///
  /// In es, this message translates to:
  /// **'v{current} → v{latest}'**
  String updateVersionTransition(String current, String latest);

  /// No description provided for @updateReleaseNotesLabel.
  ///
  /// In es, this message translates to:
  /// **'Novedades'**
  String get updateReleaseNotesLabel;

  /// No description provided for @updateDefaultNotes.
  ///
  /// In es, this message translates to:
  /// **'Mejoras de rendimiento, estabilidad y correcciones.'**
  String get updateDefaultNotes;

  /// No description provided for @updateDownloading.
  ///
  /// In es, this message translates to:
  /// **'Descargando actualización…'**
  String get updateDownloading;

  /// No description provided for @updatePermissionNeeded.
  ///
  /// In es, this message translates to:
  /// **'Activa «Instalar apps desconocidas» para Perdón por pasarme y vuelve a pulsar Instalar.'**
  String get updatePermissionNeeded;

  /// No description provided for @updateDownloadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo descargar automáticamente. Puedes abrir la release en GitHub.'**
  String get updateDownloadError;

  /// No description provided for @updateActionNow.
  ///
  /// In es, this message translates to:
  /// **'Actualizar ahora'**
  String get updateActionNow;

  /// No description provided for @updateActionInstallAgain.
  ///
  /// In es, this message translates to:
  /// **'Instalar actualización'**
  String get updateActionInstallAgain;

  /// No description provided for @updateActionOpenGithub.
  ///
  /// In es, this message translates to:
  /// **'Abrir en GitHub'**
  String get updateActionOpenGithub;

  /// No description provided for @updateActionLater.
  ///
  /// In es, this message translates to:
  /// **'Más tarde'**
  String get updateActionLater;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
