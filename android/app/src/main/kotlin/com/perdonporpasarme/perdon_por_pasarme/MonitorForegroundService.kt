package com.perdonporpasarme.perdon_por_pasarme

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.SystemClock
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit

class MonitorForegroundService : Service() {

    private var scheduler: ScheduledExecutorService? = null
    private var monitorTask: ScheduledFuture<*>? = null
    private var lastFallbackBlockedPackage: String? = null
    private var lastFallbackBlockedAtMs: Long = 0L

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        startForegroundCompat()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_DISMISS_OVERLAY) {
            BlockerOverlayManager.dismiss(this)
            if (isRunning) {
                return START_STICKY
            }
            if (!BlockerPreferences.hasRules(this)) {
                stopSelf()
                return START_NOT_STICKY
            }
        }
        if (intent?.action == ACTION_STOP) {
            BlockerOverlayManager.dismiss(this)
            stopSelf()
            return START_NOT_STICKY
        }

        startForegroundCompat()
        isRunning = true
        ensureMonitoringScheduled()
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onTaskRemoved(rootIntent: Intent?) {
        try {
            if (BlockerPreferences.hasRules(this)) {
                scheduleRestart()
            }
        } catch (_: Throwable) {
            // Never crash on task removal.
        }
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        isRunning = false
        try {
            monitorTask?.cancel(true)
            monitorTask = null
            scheduler?.shutdownNow()
            scheduler = null
        } catch (_: Throwable) {
            // Ignore shutdown errors.
        }
        super.onDestroy()
    }

    private fun startForegroundCompat() {
        val notification = buildNotification()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (_: Throwable) {
            // Prevent crash on strict OEM foreground policies.
        }
    }

    private fun createNotificationChannel() {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return
        val channel = NotificationChannel(
            NOTIFICATION_CHANNEL_ID,
            getString(R.string.monitor_notification_channel_name),
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = getString(R.string.monitor_notification_text)
            setShowBadge(false)
            enableVibration(false)
            enableLights(false)
            setSound(null, null)
        }
        manager.createNotificationChannel(channel)

        val warningChannel = NotificationChannel(
            WARNING_NOTIFICATION_CHANNEL_ID,
            getString(R.string.warning_notification_channel_name),
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = getString(R.string.warning_notification_channel_desc)
            enableVibration(true)
            setShowBadge(true)
        }
        manager.createNotificationChannel(warningChannel)
    }

    private fun showLimitWarningNotification(rule: NativeBlockRule) {
        try {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return
            val launchIntent = Intent(this, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            val notificationId =
                WARNING_NOTIFICATION_ID_BASE + (rule.packageName.hashCode() and 0x0FFF)
            val pendingIntent = PendingIntent.getActivity(
                this,
                notificationId,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val days = rule.punishmentDays.coerceAtLeast(1)
            val title = getString(R.string.warning_notification_title, rule.appLabel)
            val body = if (days == 1) {
                getString(R.string.warning_notification_text_one_day)
            } else {
                getString(R.string.warning_notification_text, days)
            }

            val notification = Notification.Builder(this, WARNING_NOTIFICATION_CHANNEL_ID)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(Notification.BigTextStyle().bigText(body))
                .setSmallIcon(android.R.drawable.ic_dialog_alert)
                .setAutoCancel(true)
                .setCategory(Notification.CATEGORY_REMINDER)
                .setContentIntent(pendingIntent)
                .build()

            manager.notify(notificationId, notification)
        } catch (_: Throwable) {
            // Ignore OEM notification restrictions safely.
        }
    }

    private fun buildNotification(): Notification {
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return Notification.Builder(this, NOTIFICATION_CHANNEL_ID)
            .setContentTitle(getString(R.string.monitor_notification_title))
            .setContentText(getString(R.string.monitor_notification_text))
            .setSmallIcon(android.R.drawable.ic_lock_idle_lock)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(pendingIntent)
            .build()
    }

    @Synchronized
    private fun ensureMonitoringScheduled() {
        if (monitorTask != null && monitorTask?.isCancelled == false) {
            return
        }
        val executor = scheduler?.takeIf { !it.isShutdown }
            ?: Executors.newSingleThreadScheduledExecutor().also { scheduler = it }

        monitorTask = executor.scheduleWithFixedDelay(
            { checkUsageAndEnforce() },
            INITIAL_DELAY_MS,
            CHECK_INTERVAL_MS,
            TimeUnit.MILLISECONDS
        )
    }

    private fun checkUsageAndEnforce() {
        try {
            val rules = BlockerPreferences.loadRules(this)
            if (rules.isEmpty()) {
                stopSelf()
                return
            }

            if (!AppUsageHelper.hasUsageStatsPermission(this)) {
                return
            }

            val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager
            if (powerManager != null && !powerManager.isInteractive) {
                return
            }

            val now = System.currentTimeMillis()
            val a11yForeground = BlockerAccessibilityService.currentForegroundPackage
            val usageForeground = AppUsageHelper.getCurrentForegroundPackage(this)

            // Never expel or fire fallback while Perdón por pasarme itself is in the foreground.
            if (a11yForeground == packageName || usageForeground == packageName) {
                return
            }

            val foregroundCandidates = listOfNotNull(usageForeground, a11yForeground)
                .filter { it.isNotBlank() && it != packageName }
                .distinct()

            // Fast 2s fallback: enforce active lockouts even if AccessibilityService missed an event.
            for (candidatePkg in foregroundCandidates) {
                val activeLocked = rules.firstOrNull { rule ->
                    rule.packageName == candidatePkg && (rule.lockedUntilEpochMs ?: 0L) > now
                }
                if (activeLocked != null) {
                    val elapsed = now - lastFallbackBlockedAtMs
                    if (candidatePkg != lastFallbackBlockedPackage || elapsed >= FALLBACK_DEBOUNCE_MS) {
                        lastFallbackBlockedPackage = candidatePkg
                        lastFallbackBlockedAtMs = now
                        BlockerAccessibilityService.requestExpelAndLockout(
                            context = this,
                            packageName = activeLocked.packageName,
                            appLabel = activeLocked.appLabel,
                            lockedUntilEpochMs = activeLocked.lockedUntilEpochMs ?: now
                        )
                    }
                    return
                }
            }

            val unlockedRules = rules.filter { rule ->
                rule.dailyLimitMinutes > 0 && (rule.lockedUntilEpochMs ?: 0L) <= now
            }
            if (unlockedRules.isEmpty()) return

            val packageNames = unlockedRules.map { it.packageName }
            val activeTrackedPkg = foregroundCandidates.firstOrNull { it in packageNames }
            val activeSinceMs = if (activeTrackedPkg == a11yForeground) {
                BlockerAccessibilityService.currentForegroundSinceMs
            } else {
                0L
            }
            val usageByPackage = AppUsageHelper.getTodayUsageMinutes(
                context = this,
                packageNames = packageNames,
                activeForegroundPackage = activeTrackedPkg,
                activeForegroundSinceMs = activeSinceMs
            )

            for (rule in unlockedRules) {
                val usedMinutes = usageByPackage[rule.packageName] ?: 0
                if (usedMinutes < rule.dailyLimitMinutes) {
                    continue
                }

                val warnedAtMs = BlockerPreferences.getWarnedAtTodayMs(this, rule.packageName, now)
                if (warnedAtMs == null) {
                    // Always notify first and grant a full 60s grace period before locking.
                    BlockerPreferences.markWarnedToday(this, rule.packageName, now)
                    showLimitWarningNotification(rule)
                    continue
                }

                val lockThreshold = rule.dailyLimitMinutes + BlockerPreferences.GRACE_PERIOD_MINUTES
                val graceElapsed = (now - warnedAtMs) >= BlockerPreferences.GRACE_PERIOD_MS
                if (usedMinutes >= lockThreshold && graceElapsed) {
                    val lockedUntil =
                        now + rule.punishmentDays.coerceAtLeast(1) * BlockerPreferences.MS_PER_DAY
                    BlockerPreferences.lockApp(this, rule.packageName, lockedUntil)

                    if (rule.packageName in foregroundCandidates) {
                        BlockerAccessibilityService.requestExpelAndLockout(
                            context = this,
                            packageName = rule.packageName,
                            appLabel = rule.appLabel,
                            lockedUntilEpochMs = lockedUntil,
                            isQuotaReachedNotice = true
                        )
                    }
                }
            }
        } catch (_: Throwable) {
            // Keep periodic executor alive even if an unexpected OEM error occurs.
        }
    }

    private fun scheduleRestart() {
        val restartIntent = Intent(applicationContext, MonitorForegroundService::class.java).apply {
            action = ACTION_START
        }
        val pendingIntent = PendingIntent.getForegroundService(
            applicationContext,
            RESTART_REQUEST_CODE,
            restartIntent,
            PendingIntent.FLAG_ONE_SHOT or PendingIntent.FLAG_IMMUTABLE
        )
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        alarmManager.set(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            SystemClock.elapsedRealtime() + RESTART_DELAY_MS,
            pendingIntent
        )
    }

    companion object {
        private const val NOTIFICATION_CHANNEL_ID = "perdon_monitor_channel"
        private const val WARNING_NOTIFICATION_CHANNEL_ID = "perdon_warning_channel"
        private const val NOTIFICATION_ID = 4102
        private const val RESTART_REQUEST_CODE = 4103
        private const val WARNING_NOTIFICATION_ID_BASE = 4200
        private const val INITIAL_DELAY_MS = 1_500L
        private const val CHECK_INTERVAL_MS = 2_000L
        private const val FALLBACK_DEBOUNCE_MS = 1_200L
        private const val RESTART_DELAY_MS = 2_000L

        const val ACTION_START = "com.perdonporpasarme.action.START_MONITOR"
        const val ACTION_STOP = "com.perdonporpasarme.action.STOP_MONITOR"
        const val ACTION_DISMISS_OVERLAY = "com.perdonporpasarme.action.DISMISS_OVERLAY"

        @Volatile
        var isRunning: Boolean = false
            private set

        fun dismissOverlay(context: Context) {
            try {
                val appContext = context.applicationContext
                val intent = Intent(appContext, MonitorForegroundService::class.java).apply {
                    action = ACTION_DISMISS_OVERLAY
                }
                appContext.startService(intent)
            } catch (_: Throwable) {
                // Ignore if background service start is restricted; AccessibilityService also dismisses.
            }
        }

        fun start(context: Context): Boolean {
            return try {
                val appContext = context.applicationContext
                val intent = Intent(appContext, MonitorForegroundService::class.java).apply {
                    action = ACTION_START
                }
                appContext.startForegroundService(intent)
                true
            } catch (_: Throwable) {
                false
            }
        }

        fun stop(context: Context) {
            try {
                val appContext = context.applicationContext
                val intent = Intent(appContext, MonitorForegroundService::class.java).apply {
                    action = ACTION_STOP
                }
                appContext.stopService(intent)
            } catch (_: Throwable) {
                // Ignore stop failures.
            }
        }
    }
}
