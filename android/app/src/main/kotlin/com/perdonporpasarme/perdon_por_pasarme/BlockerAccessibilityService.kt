package com.perdonporpasarme.perdon_por_pasarme

import android.accessibilityservice.AccessibilityService
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.accessibility.AccessibilityEvent

class BlockerAccessibilityService : AccessibilityService() {

    private val mainHandler = Handler(Looper.getMainLooper())
    private var cachedLauncherPackages: Set<String>? = null

    override fun onServiceConnected() {
        super.onServiceConnected()
        isServiceRunning = true
        instance = this
        cachedLauncherPackages = resolveLauncherPackages()
        if (BlockerPreferences.hasRules(this)) {
            MonitorForegroundService.start(this)
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            return
        }

        val pkg = event.packageName?.toString()?.trim()
        if (pkg.isNullOrEmpty()) return

        if (isSystemOverlayPackage(pkg)) return

        if (pkg != currentForegroundPackage) {
            currentForegroundPackage = pkg
            currentForegroundSinceMs = System.currentTimeMillis()
        }

        if (pkg == packageName) {
            BlockerOverlayManager.dismiss(this)
            return
        }
        if (isLauncherPackage(pkg)) return

        val now = System.currentTimeMillis()
        val lockedRule = BlockerPreferences.findActiveLockout(this, pkg, now) ?: return

        // 1. Cover the blocked app immediately on frame 1 with the native overlay shield.
        BlockerOverlayManager.show(
            context = this,
            packageName = lockedRule.packageName,
            appLabel = lockedRule.appLabel,
            lockedUntilEpochMs = lockedRule.lockedUntilEpochMs ?: now,
            isQuotaReachedNotice = false,
            onDismissToHome = {
                try {
                    performGlobalAction(GLOBAL_ACTION_HOME)
                } catch (_: Throwable) {
                    // Ignore home action errors.
                }
            }
        )

        // 2. Always expel immediately to Home on every attempt so the user can never enter.
        try {
            performGlobalAction(GLOBAL_ACTION_HOME)
        } catch (_: Throwable) {
            // Proceed to launch lockout activity even if global action fails.
        }
        currentForegroundPackage = null
        currentForegroundSinceMs = 0L

        if (!markLockoutDispatchedIfAllowed(pkg, now)) {
            return
        }

        launchLockoutActivity(
            packageName = lockedRule.packageName,
            appLabel = lockedRule.appLabel,
            lockedUntilEpochMs = lockedRule.lockedUntilEpochMs ?: now,
            isQuotaReachedNotice = false
        )
    }

    override fun onInterrupt() {
        // No-op: service continues listening as soon as interrupted state ends.
    }

    override fun onDestroy() {
        BlockerOverlayManager.dismiss(this)
        isServiceRunning = false
        if (instance === this) {
            instance = null
        }
        super.onDestroy()
    }

    private fun expelAndLaunchLockout(
        packageName: String,
        appLabel: String,
        lockedUntilEpochMs: Long,
        isQuotaReachedNotice: Boolean = false
    ) {
        if (currentForegroundPackage == this.packageName) {
            return
        }
        currentForegroundPackage = null
        currentForegroundSinceMs = 0L

        BlockerOverlayManager.show(
            context = this,
            packageName = packageName,
            appLabel = appLabel,
            lockedUntilEpochMs = lockedUntilEpochMs,
            isQuotaReachedNotice = isQuotaReachedNotice,
            onDismissToHome = {
                try {
                    performGlobalAction(GLOBAL_ACTION_HOME)
                } catch (_: Throwable) {
                    // Ignore home action errors.
                }
            }
        )

        try {
            performGlobalAction(GLOBAL_ACTION_HOME)
        } catch (_: Throwable) {
            // Proceed to launch lockout activity even if global action fails.
        }

        launchLockoutActivity(
            packageName = packageName,
            appLabel = appLabel,
            lockedUntilEpochMs = lockedUntilEpochMs,
            isQuotaReachedNotice = isQuotaReachedNotice
        )
    }

    private fun launchLockoutActivity(
        packageName: String,
        appLabel: String,
        lockedUntilEpochMs: Long,
        isQuotaReachedNotice: Boolean
    ) {
        mainHandler.postDelayed({
            BlockerOverlayManager.launchLockoutActivityCompat(
                context = this,
                packageName = packageName,
                appLabel = appLabel,
                lockedUntilEpochMs = lockedUntilEpochMs,
                isQuotaReachedNotice = isQuotaReachedNotice
            )
        }, HOME_TRANSITION_DELAY_MS)
    }

    private fun isSystemOverlayPackage(pkg: String): Boolean {
        return pkg == "com.android.systemui" ||
            pkg == "android" ||
            pkg == "com.miui.notification" ||
            pkg == "com.miui.securitycenter" ||
            pkg == "com.android.permissioncontroller" ||
            pkg.contains("inputmethod", ignoreCase = true) ||
            pkg.contains("keyboard", ignoreCase = true)
    }

    private fun isLauncherPackage(pkg: String): Boolean {
        val launchers = cachedLauncherPackages ?: resolveLauncherPackages().also {
            cachedLauncherPackages = it
        }
        return pkg in launchers
    }

    private fun resolveLauncherPackages(): Set<String> {
        return try {
            val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
            val resolved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.queryIntentActivities(
                    homeIntent,
                    PackageManager.ResolveInfoFlags.of(0L)
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.queryIntentActivities(homeIntent, 0)
            }
            resolved.mapNotNull { it.activityInfo?.packageName }.toSet()
        } catch (_: Throwable) {
            emptySet()
        }
    }

    companion object {
        private const val DEBOUNCE_MS = 1_200L
        private const val HOME_TRANSITION_DELAY_MS = 140L

        private val dispatchLock = Any()
        private var lastDispatchedPackage: String? = null
        private var lastDispatchedAtMs: Long = 0L

        @Volatile
        var isServiceRunning: Boolean = false
            private set

        @Volatile
        var currentForegroundPackage: String? = null
            private set

        @Volatile
        var currentForegroundSinceMs: Long = 0L
            private set

        @Volatile
        private var instance: BlockerAccessibilityService? = null

        fun markLockoutDispatchedIfAllowed(
            packageName: String,
            nowMs: Long = System.currentTimeMillis()
        ): Boolean {
            synchronized(dispatchLock) {
                if (packageName == lastDispatchedPackage &&
                    (nowMs - lastDispatchedAtMs) < DEBOUNCE_MS
                ) {
                    return false
                }
                lastDispatchedPackage = packageName
                lastDispatchedAtMs = nowMs
                return true
            }
        }

        fun isAccessibilityEnabled(context: Context): Boolean {
            if (isServiceRunning) return true
            return try {
                val enabled = Settings.Secure.getInt(
                    context.contentResolver,
                    Settings.Secure.ACCESSIBILITY_ENABLED,
                    0
                )
                if (enabled != 1) return false

                val enabledServices = Settings.Secure.getString(
                    context.contentResolver,
                    Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
                ) ?: return false

                val expectedComponent = ComponentName(
                    context,
                    BlockerAccessibilityService::class.java
                )
                val fullName = expectedComponent.flattenToString()
                val shortName = expectedComponent.flattenToShortString()

                enabledServices.split(':').any { entry ->
                    entry.equals(fullName, ignoreCase = true) ||
                        entry.equals(shortName, ignoreCase = true)
                }
            } catch (_: Throwable) {
                false
            }
        }

        fun requestExpelAndLockout(
            context: Context,
            packageName: String,
            appLabel: String,
            lockedUntilEpochMs: Long,
            isQuotaReachedNotice: Boolean = false
        ) {
            if (!markLockoutDispatchedIfAllowed(packageName)) {
                return
            }

            val activeService = instance
            if (activeService != null) {
                activeService.mainHandler.post {
                    activeService.expelAndLaunchLockout(
                        packageName = packageName,
                        appLabel = appLabel,
                        lockedUntilEpochMs = lockedUntilEpochMs,
                        isQuotaReachedNotice = isQuotaReachedNotice
                    )
                }
                return
            }

            BlockerOverlayManager.show(
                context = context,
                packageName = packageName,
                appLabel = appLabel,
                lockedUntilEpochMs = lockedUntilEpochMs,
                isQuotaReachedNotice = isQuotaReachedNotice
            )

            BlockerOverlayManager.launchLockoutActivityCompat(
                context = context,
                packageName = packageName,
                appLabel = appLabel,
                lockedUntilEpochMs = lockedUntilEpochMs,
                isQuotaReachedNotice = isQuotaReachedNotice
            )
        }
    }
}
