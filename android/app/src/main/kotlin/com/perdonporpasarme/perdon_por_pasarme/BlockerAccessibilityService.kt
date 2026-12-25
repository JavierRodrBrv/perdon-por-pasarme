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

        // Our own shield window must never dismiss itself nor count as "app in foreground".
        if (pkg == packageName && isOwnOverlayWindowEvent(event)) return

        if (pkg != currentForegroundPackage) {
            currentForegroundPackage = pkg
            currentForegroundSinceMs = System.currentTimeMillis()
        }

        if (pkg == packageName) {
            // MainActivity is really in front now: safe to remove the shield.
            BlockerOverlayManager.dismiss(this)
            return
        }
        if (isLauncherPackage(pkg)) {
            // User reached Home / Recents (system nav or "Salir al inicio").
            BlockerOverlayManager.dismiss(this)
            return
        }

        val now = System.currentTimeMillis()
        val lockedRule = BlockerPreferences.findActiveLockout(this, pkg, now)
        if (lockedRule == null) {
            // Switched to an unlocked app (e.g. from Recents) while the shield was up.
            BlockerOverlayManager.dismiss(this)
            return
        }

        enforceLockout(
            packageName = lockedRule.packageName,
            appLabel = lockedRule.appLabel,
            lockedUntilEpochMs = lockedRule.lockedUntilEpochMs ?: now,
            isQuotaReachedNotice = false
        )
    }

    /**
     * Direct lockout enforcement:
     * Expels the user from the blocked app to Home and immediately launches Perdón por pasarme
     * into the lockout / apology flow (no intermediate native overlay modal).
     */
    private fun enforceLockout(
        packageName: String,
        appLabel: String,
        lockedUntilEpochMs: Long,
        isQuotaReachedNotice: Boolean
    ) {
        goHome()
        currentForegroundPackage = null
        currentForegroundSinceMs = 0L
        if (!markLockoutDispatchedIfAllowed(packageName)) return
        launchLockoutActivity(
            packageName = packageName,
            appLabel = appLabel,
            lockedUntilEpochMs = lockedUntilEpochMs,
            isQuotaReachedNotice = isQuotaReachedNotice
        )
    }

    private fun goHome() {
        try {
            performGlobalAction(GLOBAL_ACTION_HOME)
        } catch (_: Throwable) {
            // Ignore home action errors.
        }
    }

    private fun isOwnOverlayWindowEvent(event: AccessibilityEvent): Boolean {
        val cls = event.className?.toString().orEmpty()
        return cls.startsWith("android.widget.") ||
            cls.startsWith("android.view.") ||
            cls.contains("BlockerOverlay")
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
            val activeService = instance
            if (activeService != null) {
                activeService.mainHandler.post {
                    if (currentForegroundPackage == activeService.packageName) return@post
                    activeService.enforceLockout(
                        packageName = packageName,
                        appLabel = appLabel,
                        lockedUntilEpochMs = lockedUntilEpochMs,
                        isQuotaReachedNotice = isQuotaReachedNotice
                    )
                }
                return
            }

            // AccessibilityService not connected: launch Perdón por pasarme directly.
            if (!markLockoutDispatchedIfAllowed(packageName)) {
                return
            }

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
