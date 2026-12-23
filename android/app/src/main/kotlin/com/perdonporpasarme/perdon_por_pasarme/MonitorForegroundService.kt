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
import android.os.SystemClock
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit

class MonitorForegroundService : Service() {

    private var scheduler: ScheduledExecutorService? = null
    private var monitorTask: ScheduledFuture<*>? = null

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        startForegroundCompat()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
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

            val now = System.currentTimeMillis()
            val unlockedRules = rules.filter { rule ->
                rule.dailyLimitMinutes > 0 && (rule.lockedUntilEpochMs ?: 0L) <= now
            }
            if (unlockedRules.isEmpty()) return

            val packageNames = unlockedRules.map { it.packageName }
            val usageByPackage = AppUsageHelper.getTodayUsageMinutes(this, packageNames)
            val foregroundPackage =
                BlockerAccessibilityService.currentForegroundPackage
                    ?: AppUsageHelper.getCurrentForegroundPackage(this)

            for (rule in unlockedRules) {
                val usedMinutes = usageByPackage[rule.packageName] ?: 0
                if (usedMinutes >= rule.dailyLimitMinutes) {
                    val lockedUntil =
                        now + rule.punishmentDays.coerceAtLeast(1) * BlockerPreferences.MS_PER_DAY
                    BlockerPreferences.lockApp(this, rule.packageName, lockedUntil)

                    if (foregroundPackage == rule.packageName) {
                        BlockerAccessibilityService.requestExpelAndLockout(
                            context = this,
                            packageName = rule.packageName,
                            appLabel = rule.appLabel,
                            lockedUntilEpochMs = lockedUntil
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
        private const val NOTIFICATION_ID = 4102
        private const val RESTART_REQUEST_CODE = 4103
        private const val INITIAL_DELAY_MS = 3_000L
        private const val CHECK_INTERVAL_MS = 15_000L
        private const val RESTART_DELAY_MS = 2_000L

        const val ACTION_START = "com.perdonporpasarme.action.START_MONITOR"
        const val ACTION_STOP = "com.perdonporpasarme.action.STOP_MONITOR"

        @Volatile
        var isRunning: Boolean = false
            private set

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
