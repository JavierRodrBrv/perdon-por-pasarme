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
      'This app is currently locked. You cannot remove the rule until the punishment ends.';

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
    return '\"Apologize for trying to reopen $appName after banning yourself from it.\"';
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
      'Watch your video and reflect. If you try again, another apology video will be recorded.';

  @override
  String get lockoutReplayAckAction => 'Understood, I accept my lockout';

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
  String get permissionsBannerTitle => 'Enable background shield';

  @override
  String permissionsBannerSubtitle(int missing) {
    return '$missing permissions missing to keep Android from killing the blocker.';
  }

  @override
  String get permissionsSheetTitle => 'Android Anti-Kill Shield';

  @override
  String get permissionsUsageTitle => 'App usage access';

  @override
  String get permissionsUsageDesc =>
      'Tracks real usage minutes (e.g. 30 min) to trigger lockout.';

  @override
  String get permissionsAccessibilityTitle => 'Accessibility service';

  @override
  String get permissionsAccessibilityDesc =>
      'Detects blocked app launches immediately even when this app is closed.';

  @override
  String get permissionsOverlayTitle => 'Display over other apps';

  @override
  String get permissionsOverlayDesc =>
      'Allows launching the lockout screen and camera from the background.';

  @override
  String get permissionsBatteryTitle => 'Unrestricted battery';

  @override
  String get permissionsBatteryDesc =>
      'Prevents Android from killing the background watchdog.';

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
  String get ruleSavedFeedback => 'Rule saved and active in watchdog.';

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
  String get permissionsAllGranted => 'Full shield active';

  @override
  String get permissionsOpenShield => 'Review Android shield';
}
