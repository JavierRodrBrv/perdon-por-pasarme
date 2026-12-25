package com.perdonporpasarme.perdon_por_pasarme

import android.Manifest
import android.content.ComponentName
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    private val mainHandler = Handler(Looper.getMainLooper())
    private val backgroundExecutor = Executors.newSingleThreadExecutor()

    private var lockoutEventSink: EventChannel.EventSink? = null

    @Volatile
    private var pendingLockout: Map<String, Any>? = null

    private var lastDeliveredLockoutPkg: String? = null
    private var lastDeliveredLockoutAtMs: Long = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractLockoutPayload(intent)?.let { payload ->
            val pkg = payload["packageName"] as? String
            lastDeliveredLockoutPkg = pkg
            lastDeliveredLockoutAtMs = System.currentTimeMillis()
            pendingLockout = payload
            clearLockoutExtras(intent)
        }
        requestNotificationPermissionIfNeeded()
    }

    override fun onResume() {
        super.onResume()
        MonitorForegroundService.dismissOverlay(this)
    }

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
            ) {
                requestPermissions(
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    REQUEST_POST_NOTIFICATIONS
                )
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        MonitorForegroundService.dismissOverlay(this)
        setIntent(intent)
        val payload = extractLockoutPayload(intent) ?: return
        clearLockoutExtras(intent)

        val pkg = payload["packageName"] as? String
        val now = System.currentTimeMillis()
        if (pkg != null &&
            pkg == lastDeliveredLockoutPkg &&
            (now - lastDeliveredLockoutAtMs) < LOCKOUT_INTENT_DEBOUNCE_MS
        ) {
            return
        }
        lastDeliveredLockoutPkg = pkg
        lastDeliveredLockoutAtMs = now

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

            "exitToHome" -> {
                result.success(exitToHome())
            }

            "getDeviceId" -> {
                result.success(computeStableDeviceHash())
            }

            "getAppVersion" -> {
                result.success(resolveAppVersion())
            }

            "installApk" -> {
                val filePath = call.argument<String>("filePath")?.trim()
                if (filePath.isNullOrEmpty()) {
                    result.error("INVALID_ARGUMENT", "filePath is required", null)
                } else {
                    handleInstallApk(filePath, result)
                }
            }

            "openExternalUrl" -> {
                val url = call.argument<String>("url")?.trim()
                if (url.isNullOrEmpty()) {
                    result.success(false)
                } else {
                    result.success(openExternalUrl(url))
                }
            }

            "shareApologyVideo" -> {
                val filePath = call.argument<String>("filePath")?.trim()
                val appLabel = call.argument<String>("appLabel")?.trim().orEmpty()
                if (filePath.isNullOrEmpty()) {
                    result.success(false)
                } else {
                    backgroundExecutor.execute {
                        val shared = shareApologyVideo(filePath, appLabel)
                        mainHandler.post { result.success(shared) }
                    }
                }
            }

            "saveApologyVideoToDevice" -> {
                val filePath = call.argument<String>("filePath")?.trim()
                val appLabel = call.argument<String>("appLabel")?.trim().orEmpty()
                if (filePath.isNullOrEmpty()) {
                    result.success(false)
                } else {
                    backgroundExecutor.execute {
                        val saved = saveApologyVideoToDevice(filePath, appLabel)
                        mainHandler.post { result.success(saved) }
                    }
                }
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
            "microphone" to microphoneGranted,
            "isXiaomiFamily" to isXiaomiDevice()
        )
    }

    private fun isXiaomiDevice(): Boolean {
        val manufacturer = Build.MANUFACTURER?.lowercase().orEmpty()
        val brand = Build.BRAND?.lowercase().orEmpty()
        return manufacturer.contains("xiaomi") ||
            manufacturer.contains("redmi") ||
            manufacturer.contains("poco") ||
            brand.contains("xiaomi") ||
            brand.contains("redmi") ||
            brand.contains("poco")
    }

    private fun openPermissionSettings(permission: String?): Boolean {
        val packageUri = Uri.parse("package:$packageName")
        if (permission == "oemBackground") {
            return openXiaomiBackgroundSettings(packageUri)
        }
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

    private fun openXiaomiBackgroundSettings(packageUri: Uri): Boolean {
        val miuiAutostart = Intent().apply {
            component = ComponentName(
                "com.miui.securitycenter",
                "com.miui.permcenter.autostart.AutoStartManagementActivity"
            )
        }
        val miuiOtherPerms = Intent("miui.intent.action.APP_PERM_EDITOR").apply {
            setClassName(
                "com.miui.securitycenter",
                "com.miui.permcenter.permissions.PermissionsEditorActivity"
            )
            putExtra("extra_pkgname", packageName)
        }
        val appDetails = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri)
        return tryStartSettingsIntent(miuiAutostart) ||
            tryStartSettingsIntent(miuiOtherPerms) ||
            tryStartSettingsIntent(appDetails)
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
        val isQuotaNotice = intent.getBooleanExtra(BlockerPreferences.EXTRA_QUOTA_NOTICE, false)

        return mapOf(
            "packageName" to pkg,
            "appLabel" to label,
            "lockedUntilEpochMs" to lockedUntil,
            "isQuotaReachedNotice" to isQuotaNotice
        )
    }

    private fun clearLockoutExtras(intent: Intent?) {
        if (intent == null) return
        intent.removeExtra(BlockerPreferences.EXTRA_LOCKOUT_PACKAGE)
        intent.removeExtra(BlockerPreferences.EXTRA_LOCKOUT_LABEL)
        intent.removeExtra(BlockerPreferences.EXTRA_LOCKED_UNTIL)
        intent.removeExtra(BlockerPreferences.EXTRA_QUOTA_NOTICE)
    }

    private fun resolveAppVersion(): String {
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0L)
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            info.versionName?.trim().takeUnless { it.isNullOrEmpty() } ?: "1.0.0"
        } catch (_: Throwable) {
            "1.0.0"
        }
    }

    private fun handleInstallApk(filePath: String, result: MethodChannel.Result) {
        val apkFile = File(filePath)
        if (!apkFile.exists() || !apkFile.isFile) {
            result.error("FILE_NOT_FOUND", "APK file does not exist: $filePath", null)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !packageManager.canRequestPackageInstalls()
        ) {
            try {
                val settingsIntent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName")
                ).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(settingsIntent)
                result.success(false)
            } catch (e: Exception) {
                result.error("PERMISSION_INTENT_FAILED", e.localizedMessage, null)
            }
            return
        }

        try {
            val apkUri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                apkFile
            )
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(apkUri, "application/vnd.android.package-archive")
                addFlags(
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK
                )
            }
            startActivity(installIntent)
            result.success(true)
        } catch (e: Exception) {
            result.error(
                "INSTALL_FAILED",
                e.localizedMessage ?: "Failed to launch APK installer",
                null
            )
        }
    }

    private fun openExternalUrl(url: String): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun exitToHome(): Boolean {
        return try {
            val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(homeIntent)
            true
        } catch (_: Throwable) {
            moveTaskToBack(true)
        }
    }

    private fun computeStableDeviceHash(): String? {
        return try {
            val androidId = Settings.Secure.getString(
                contentResolver,
                Settings.Secure.ANDROID_ID
            )?.trim()
            if (androidId.isNullOrEmpty()) return null
            val digest = MessageDigest.getInstance("SHA-256")
                .digest("perdon_device_$androidId".toByteArray(Charsets.UTF_8))
            digest.joinToString("") { byte -> "%02x".format(byte) }
        } catch (_: Throwable) {
            null
        }
    }

    private fun sanitizeFileSlug(raw: String): String {
        val normalized = raw.lowercase()
            .replace(Regex("[^a-z0-9]+"), "_")
            .trim('_')
        return normalized.ifEmpty { "disculpa" }
    }

    private fun shareApologyVideo(filePath: String, appLabel: String): Boolean {
        return try {
            val sourceFile = File(filePath)
            if (!sourceFile.exists() || !sourceFile.isFile) return false

            val shareDir = File(cacheDir, "shared_apologies").apply { mkdirs() }
            val slug = sanitizeFileSlug(appLabel)
            val targetFile = File(shareDir, "perdon_${slug}_${System.currentTimeMillis()}.mp4")
            sourceFile.copyTo(targetFile, overwrite = true)

            val contentUri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                targetFile
            )

            val shareIntent = Intent(Intent.ACTION_SEND).apply {
                type = "video/mp4"
                putExtra(Intent.EXTRA_STREAM, contentUri)
                if (appLabel.isNotEmpty()) {
                    putExtra(
                        Intent.EXTRA_TEXT,
                        "Mi disculpa en Perdón por pasarme ($appLabel)"
                    )
                }
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }

            val chooser = Intent.createChooser(shareIntent, null).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            mainHandler.post {
                try {
                    startActivity(chooser)
                } catch (_: Throwable) {
                    // Ignore chooser launch failures safely.
                }
            }
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun saveApologyVideoToDevice(filePath: String, appLabel: String): Boolean {
        return try {
            val sourceFile = File(filePath)
            if (!sourceFile.exists() || !sourceFile.isFile) return false

            val slug = sanitizeFileSlug(appLabel)
            val displayName = "perdon_${slug}_${System.currentTimeMillis()}.mp4"

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Video.Media.DISPLAY_NAME, displayName)
                    put(MediaStore.Video.Media.MIME_TYPE, "video/mp4")
                    put(
                        MediaStore.Video.Media.RELATIVE_PATH,
                        "${Environment.DIRECTORY_MOVIES}/PerdonPorPasarme"
                    )
                    put(MediaStore.Video.Media.IS_PENDING, 1)
                }
                val resolver = applicationContext.contentResolver
                val collection = MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                val uri = resolver.insert(collection, values) ?: return false

                resolver.openOutputStream(uri)?.use { out ->
                    sourceFile.inputStream().use { input ->
                        input.copyTo(out)
                    }
                } ?: run {
                    resolver.delete(uri, null, null)
                    return false
                }

                values.clear()
                values.put(MediaStore.Video.Media.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
                true
            } else {
                @Suppress("DEPRECATION")
                val moviesDir = File(
                    Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MOVIES),
                    "PerdonPorPasarme"
                ).apply { mkdirs() }
                val destFile = File(moviesDir, displayName)
                sourceFile.copyTo(destFile, overwrite = true)
                MediaScannerConnection.scanFile(
                    applicationContext,
                    arrayOf(destFile.absolutePath),
                    arrayOf("video/mp4"),
                    null
                )
                true
            }
        } catch (_: Throwable) {
            false
        }
    }

    companion object {
        private const val METHOD_CHANNEL = "com.perdonporpasarme/blocker"
        private const val EVENT_CHANNEL = "com.perdonporpasarme/lockout_events"
        // Short debounce absorbs rapid duplicate lockout intents without dropping
        // a legitimate new attempt when the user re-opens a blocked app.
        private const val LOCKOUT_INTENT_DEBOUNCE_MS = 1_000L
        private const val REQUEST_POST_NOTIFICATIONS = 4301
    }
}
