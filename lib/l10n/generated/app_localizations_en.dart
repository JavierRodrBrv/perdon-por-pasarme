// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Perdón por pasarme';

  @override
  String get navControl => 'Control';

  @override
  String get navRules => 'Rules';

  @override
  String get navGallery => 'Apologies';

  @override
  String get homeGreeting => 'Active Android protection';

  @override
  String homeMonitoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count monitored apps',
      one: '1 monitored app',
      zero: 'No monitored apps',
    );
    return '$_temp0';
  }

  @override
  String homeLockedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count locked',
      one: '1 locked',
      zero: 'None locked',
    );
    return '$_temp0';
  }

  @override
  String get homeApologiesThisMonth => 'Recorded apologies';

  @override
  String homeVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos',
      one: '1 video',
      zero: '0 videos',
    );
    return '$_temp0';
  }

  @override
  String get homeSupervisedApps => 'Supervised apps';

  @override
  String get homeEmptyTitle => 'No apps restricted yet';

  @override
  String get homeEmptySubtitle =>
      'Pick the apps you want to limit, set your daily minutes and punishment days.';

  @override
  String get homeAddFirstApp => 'Choose apps';

  @override
  String get statusBlocked => 'Locked';

  @override
  String get statusWarning => 'Near limit';

  @override
  String get statusOnTrack => 'On track';

  @override
  String cardLimitPunishment(int minutes, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Limit $minutes min · Lockout $_temp0';
  }

  @override
  String cardRemainingMinutes(int used, int limit) {
    return '$used / $limit min';
  }

  @override
  String get cardBlockedHint => 'Opening it triggers the 10s apology camera';

  @override
  String cardBlockedDuration(int days, int hours) {
    return '${days}d ${hours}h left';
  }

  @override
  String cardBlockedHoursOnly(int hours, int minutes) {
    return '${hours}h ${minutes}m left';
  }

  @override
  String get ruleEditorTitle => 'Configure rule';

  @override
  String get ruleSelectApp => 'Select application';

  @override
  String get ruleSearchApps => 'Search installed app...';

  @override
  String get ruleDailyLimitLabel => 'Daily usage limit';

  @override
  String ruleDailyLimitValue(int minutes) {
    return '$minutes min';
  }

  @override
  String get rulePunishmentDaysLabel => 'Punishment days (lockout)';

  @override
  String rulePunishmentDaysValue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get ruleMinOneDay => '1 day (min.)';

  @override
  String get ruleExampleThreeDays => '3 days (ex.)';

  @override
  String get ruleExampleThirtyMin => '30 min (ex.)';

  @override
  String get ruleContractTitle => 'Lockout contract';

  @override
  String ruleContractBody(int minutes, String appName, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'If you exceed $minutes minutes on $appName, it locks for $_temp0. Every attempt launches the front camera for 10 seconds to apologize.';
  }

  @override
  String get ruleSaveAction => 'Save rule';

  @override
  String get ruleDeleteAction => 'Delete rule';

  @override
  String get ruleSimulateLockoutAction => 'Test lockout & camera (10s)';

  @override
  String get ruleLockedCannotDelete =>
      'This app is currently locked. You cannot edit or remove the rule until the punishment ends.';

  @override
  String get ruleUsedTodayLocked =>
      'You already used this app today. You cannot edit or remove the rule until midnight (00:00).';

  @override
  String lockoutHeaderBlocked(String appName) {
    return '$appName locked';
  }

  @override
  String lockoutCannotAccess(String appName, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'You cannot access $appName for $_temp0.';
  }

  @override
  String get lockoutRecLabel => 'REC';

  @override
  String get lockoutSavedLabel => 'SAVED';

  @override
  String get lockoutCameraActive => 'Front camera active';

  @override
  String lockoutApologyPrompt(String appName) {
    return 'Apologize for trying to open $appName.';
  }

  @override
  String get lockoutRecordingStatus => 'Automatically recording apology…';

  @override
  String get lockoutSavingStatus => 'Saving locally and syncing to cloud…';

  @override
  String get lockoutDoneStatus => 'Apology saved. Honor your commitment.';

  @override
  String get lockoutReturnAction => 'Return to Perdón por pasarme';

  @override
  String get lockoutExitHomeAction => 'Exit to Home';

  @override
  String get lockoutCameraUnavailable =>
      'Camera unavailable on this device; logging relapse record.';

  @override
  String get lockoutReplayBadge => 'YOUR LAST APOLOGY';

  @override
  String lockoutReplayTitle(String appName) {
    return 'You already apologized for trying to open $appName.';
  }

  @override
  String get lockoutReplayWarning =>
      'Watch your video and reflect until this punishment ends.';

  @override
  String get lockoutReplayAckAction => 'Understood, I accept my lockout';

  @override
  String get lockoutQuotaBadge => 'LIMIT REACHED';

  @override
  String lockoutQuotaTitle(String appName) {
    return 'You reached your limit on $appName';
  }

  @override
  String lockoutQuotaBody(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'This app is now locked for $_temp0. If you open it again, the front camera will start automatically so you can record yourself reflecting and stay off it.';
  }

  @override
  String get lockoutQuotaAckAction => 'Got it';

  @override
  String get galleryTitle => 'My apologies';

  @override
  String get gallerySubtitle => 'Relapse log';

  @override
  String get galleryEmptyTitle => 'Zero relapses recorded';

  @override
  String get galleryEmptySubtitle =>
      'Whenever you try to open a locked app, your 10-second apology clip appears here.';

  @override
  String get galleryStatusSynced => 'Cloud';

  @override
  String get galleryStatusPending => 'Local';

  @override
  String get galleryVisibilityPrivate => 'Private';

  @override
  String get galleryVisibilityPublic => 'Public';

  @override
  String get galleryRetrySync => 'Sync pending';

  @override
  String get gallerySocialSoon => 'Social feed coming soon';

  @override
  String get permissionsBannerTitle => 'Set up permissions';

  @override
  String permissionsBannerSubtitle(int missing) {
    return '$missing permissions missing so app locks always work reliably.';
  }

  @override
  String get permissionsSheetTitle => 'Required permissions';

  @override
  String get permissionsUsageTitle => 'Usage time access';

  @override
  String get permissionsUsageDesc =>
      'Measures your real usage time to lock apps when you pass your limit.';

  @override
  String get permissionsAccessibilityTitle => 'Blocked app detection';

  @override
  String get permissionsAccessibilityDesc =>
      'Detects immediately when you open a locked app even if this app is closed.';

  @override
  String get permissionsOverlayTitle => 'Display over other apps';

  @override
  String get permissionsOverlayDesc =>
      'Allows showing the lock screen and camera when you open a locked app.';

  @override
  String get permissionsBatteryTitle => 'Background activity';

  @override
  String get permissionsBatteryDesc =>
      'Keeps protection running reliably in the background.';

  @override
  String get permissionsCameraTitle => 'Camera & microphone';

  @override
  String get permissionsCameraDesc =>
      'Automatically records the 10-second apology video.';

  @override
  String get permissionsGranted => 'Active';

  @override
  String get permissionsConfigure => 'Enable';

  @override
  String get permissionsRefresh => 'Check again';

  @override
  String get preferencesTitle => 'Appearance & system';

  @override
  String get themeSectionLabel => 'Liquid Glass theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeHelper =>
      'Automatically syncs with your phone light or dark mode.';

  @override
  String get cloudSectionLabel => 'Cloud sync';

  @override
  String get cloudConnected => 'Connected to Firebase';

  @override
  String get cloudLocalOnly => 'Local mode (no cloud credentials)';

  @override
  String get genericError => 'Something unexpected happened. Please try again.';

  @override
  String get closeAction => 'Close';

  @override
  String get homeDisciplineLabel => 'On track';

  @override
  String get homeSyncTooltip => 'Sync usage';

  @override
  String get homeAddRuleTooltip => 'Add rule';

  @override
  String get ruleSelectAppHint => 'Tap to choose an installed app';

  @override
  String get ruleNoInstalledApps => 'No installed apps found';

  @override
  String get ruleDefaultAppPlaceholder => 'this app';

  @override
  String get ruleSavedFeedback => 'Rule saved and active.';

  @override
  String get ruleDeletedFeedback => 'Rule removed.';

  @override
  String get ruleSelectAppRequired => 'Select an application first.';

  @override
  String lockoutPillBlockedDays(String appName, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
    );
    return '$appName locked · $_temp0';
  }

  @override
  String get lockoutPreparingStatus => 'Preparing front camera…';

  @override
  String galleryDaysRemainingTag(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String get galleryVideoMissing =>
      'Video file is no longer available on this device.';

  @override
  String gallerySyncSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count apologies synced',
      one: '1 apology synced',
      zero: 'Everything synced',
    );
    return '$_temp0';
  }

  @override
  String get galleryPlayVideo => 'Play apology';

  @override
  String get galleryShareAction => 'Share';

  @override
  String get galleryShareSheetTitle => 'Share apology';

  @override
  String get galleryShareAppsTitle => 'Share to other apps';

  @override
  String get galleryShareAppsDesc =>
      'Send the video to WhatsApp, Instagram, Telegram and more.';

  @override
  String get galleryDownloadDeviceTitle => 'Download to device';

  @override
  String get galleryDownloadDeviceDesc =>
      'Save a copy of the video to your phone gallery.';

  @override
  String get galleryDownloadSuccess => 'Video saved to your device gallery.';

  @override
  String get galleryActionFailed =>
      'Could not complete this action for the video.';

  @override
  String get permissionsAllGranted => 'All permissions active';

  @override
  String get permissionsOpenShield => 'App permissions';

  @override
  String get permissionsXiaomiTitle => 'Autostart (Xiaomi)';

  @override
  String get permissionsXiaomiDesc =>
      'Enable Autostart so MIUI does not stop the blocker when clearing recent apps.';

  @override
  String get updateCheckAction => 'Check for updates';

  @override
  String get updateChecking => 'Checking for updates…';

  @override
  String get updateUpToDate => 'You already have the latest version installed.';

  @override
  String get updateAvailableTitle => 'New version available';

  @override
  String updateVersionTransition(String current, String latest) {
    return 'v$current → v$latest';
  }

  @override
  String get updateReleaseNotesLabel => 'What\'s new';

  @override
  String get updateDefaultNotes =>
      'Performance improvements, stability and bug fixes.';

  @override
  String get updateDownloading => 'Downloading update…';

  @override
  String get updatePermissionNeeded =>
      'Enable \'Install unknown apps\' for Perdón por pasarme and tap Install again.';

  @override
  String get updateDownloadError =>
      'Could not download automatically. You can open the release on GitHub.';

  @override
  String get updateActionNow => 'Update now';

  @override
  String get updateActionInstallAgain => 'Install update';

  @override
  String get updateActionOpenGithub => 'Open on GitHub';

  @override
  String get updateActionLater => 'Later';
}
