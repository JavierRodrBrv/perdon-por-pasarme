package com.perdonporpasarme.perdon_por_pasarme

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    private val mainHandler = Handler(Looper.getMainLooper())
    private val backgroundExecutor = Executors.newSingleThreadExecutor()

    private var lockoutEventSink: EventChannel.EventSink? = null

    @Volatile
    private var pendingLockout: Map<String, Any>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractLockoutPayload(intent)?.let { payload ->
            pendingLockout = payload
            clearLockoutExtras(intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val payload = extractLockoutPayload(intent) ?: return
        clearLockoutExtras(intent)

        val sink = lockoutEventSink
        if (sink != null) {
            mainHandler.post { sink.success(payload) }
        } else {
            pendingLockout = payload
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EVENT_CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                lockoutEventSink = events
            }

            override fun onCancel(arguments: Any?) {
                lockoutEventSink = null
            }
        })

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL
        ).setMethodCallHandler { call, result ->
            handleMethodCall(call, result)
        }
    }

    override fun onDestroy() {
        lockoutEventSink = null
        backgroundExecutor.shutdown()
        super.onDestroy()
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getPermissionsStatus" -> {
                result.success(getPermissionsStatus())
            }

            "openPermissionSettings" -> {
                val permission = call.argument<String>("permission")
                    ?: (call.arguments as? String)
                result.success(openPermissionSettings(permission))
            }

            "getInstalledApps" -> {
                backgroundExecutor.execute {
                    val apps = AppUsageHelper.getInstalledLaunchableApps(applicationContext)
                    mainHandler.post { result.success(apps) }
                }
            }

            "getTodayUsageMinutes" -> {
                val rawPackages = call.argument<List<*>>("packageNames") ?: emptyList<Any>()
                val packageNames = rawPackages.mapNotNull { it as? String }
                backgroundExecutor.execute {
                    val usage = AppUsageHelper.getTodayUsageMinutes(applicationContext, packageNames)
                    mainHandler.post { result.success(usage) }
                }
            }

            "syncRulesToNative" -> {
                val rawRules = call.argument<List<*>>("rules") ?: emptyList<Any>()
                val parsedRules = parseRules(rawRules)
                BlockerPreferences.saveRules(applicationContext, parsedRules)
                if (parsedRules.isNotEmpty()) {
                    MonitorForegroundService.start(applicationContext)
                } else {
                    MonitorForegroundService.stop(applicationContext)
                }
                result.success(true)
            }

            "getNativeLockedRules" -> {
                result.success(BlockerPreferences.getActiveLockedMap(applicationContext))
            }

            "getPendingLockout" -> {
                val current = pendingLockout
                pendingLockout = null
                result.success(current)
            }

            "startMonitoringService" -> {
                result.success(MonitorForegroundService.start(applicationContext))
            }

            else -> result.notImplemented()
        }
    }

    private fun getPermissionsStatus(): Map<String, Boolean> {
        val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager
        val batteryIgnored = try {
            powerManager?.isIgnoringBatteryOptimizations(packageName) == true
        } catch (_: Throwable) {
            false
        }

        val overlayGranted = try {
            Settings.canDrawOverlays(this)
        } catch (_: Throwable) {
            false
        }

        val cameraGranted =
            checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
        val microphoneGranted =
            checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

        return mapOf(
            "usageStats" to AppUsageHelper.hasUsageStatsPermission(this),
            "accessibility" to BlockerAccessibilityService.isAccessibilityEnabled(this),
            "overlay" to overlayGranted,
            "batteryOptimizationIgnored" to batteryIgnored,
            "camera" to cameraGranted,
            "microphone" to microphoneGranted
        )
    }

    private fun openPermissionSettings(permission: String?): Boolean {
        val packageUri = Uri.parse("package:$packageName")
        val primaryIntent: Intent = when (permission) {
            "usageStats" -> Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            "accessibility" -> Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
            "overlay" -> Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, packageUri)
            "battery" -> Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, packageUri)
            "camera", "microphone" -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri)
            else -> return false
        }

        val fallbackIntent: Intent? = when (permission) {
            "overlay" -> Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION)
            "battery" -> Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            else -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri)
        }

        return tryStartSettingsIntent(primaryIntent) ||
            (fallbackIntent != null && tryStartSettingsIntent(fallbackIntent))
    }

    private fun tryStartSettingsIntent(intent: Intent): Boolean {
        return try {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun parseRules(rawRules: List<*>): List<NativeBlockRule> {
        val rules = ArrayList<NativeBlockRule>(rawRules.size)
        for (item in rawRules) {
            val map = item as? Map<*, *> ?: continue
            val pkg = (map["packageName"] as? String)?.trim()
            if (pkg.isNullOrEmpty()) continue
            val label = (map["appLabel"] as? String)?.trim().takeUnless { it.isNullOrEmpty() } ?: pkg
            val limitMinutes = (map["dailyLimitMinutes"] as? Number)?.toInt()?.coerceAtLeast(0) ?: 0
            val punishmentDays = (map["punishmentDays"] as? Number)?.toInt()?.coerceAtLeast(1) ?: 1
            val lockedUntil = (map["lockedUntilEpochMs"] as? Number)?.toLong()?.takeIf { it > 0L }

            rules.add(
                NativeBlockRule(
                    packageName = pkg,
                    appLabel = label,
                    dailyLimitMinutes = limitMinutes,
                    punishmentDays = punishmentDays,
                    lockedUntilEpochMs = lockedUntil
                )
            )
        }
        return rules
    }

    private fun extractLockoutPayload(intent: Intent?): Map<String, Any>? {
        if (intent == null) return null
        val pkg = intent.getStringExtra(BlockerPreferences.EXTRA_LOCKOUT_PACKAGE)?.trim()
        if (pkg.isNullOrEmpty()) return null

        val label = intent.getStringExtra(BlockerPreferences.EXTRA_LOCKOUT_LABEL)?.trim()
            .takeUnless { it.isNullOrEmpty() }
            ?: pkg
        val lockedUntil = intent.getLongExtra(BlockerPreferences.EXTRA_LOCKED_UNTIL, 0L)

        return mapOf(
            "packageName" to pkg,
            "appLabel" to label,
            "lockedUntilEpochMs" to lockedUntil
        )
    }

    private fun clearLockoutExtras(intent: Intent?) {
        if (intent == null) return
        intent.removeExtra(BlockerPreferences.EXTRA_LOCKOUT_PACKAGE)
        intent.removeExtra(BlockerPreferences.EXTRA_LOCKOUT_LABEL)
        intent.removeExtra(BlockerPreferences.EXTRA_LOCKED_UNTIL)
    }

    companion object {
        private const val METHOD_CHANNEL = "com.perdonporpasarme/blocker"
        private const val EVENT_CHANNEL = "com.perdonporpasarme/lockout_events"
    }
}
