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
    private var lastBlockedPackage: String? = null
    private var lastBlockedAtMs: Long = 0L
    private var cachedLauncherPackages: Set<String>? = null

    override fun onServiceConnected() {
        super.onServiceConnected()
        isServiceRunning = true
        instance = this
        cachedLauncherPackages = resolveLauncherPackages()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            return
        }

        val pkg = event.packageName?.toString()?.trim()
        if (pkg.isNullOrEmpty()) return

        if (isSystemOverlayPackage(pkg)) return

        currentForegroundPackage = pkg

        if (pkg == packageName || isLauncherPackage(pkg)) return

        val now = System.currentTimeMillis()
        val lockedRule = BlockerPreferences.findActiveLockout(this, pkg, now) ?: return

        if (pkg == lastBlockedPackage && (now - lastBlockedAtMs) < DEBOUNCE_MS) {
            return
        }
        lastBlockedPackage = pkg
        lastBlockedAtMs = now

        expelAndLaunchLockout(
            packageName = lockedRule.packageName,
            appLabel = lockedRule.appLabel,
            lockedUntilEpochMs = lockedRule.lockedUntilEpochMs ?: now
        )
    }

    override fun onInterrupt() {
        // No-op: service continues listening as soon as interrupted state ends.
    }

    override fun onDestroy() {
        isServiceRunning = false
        if (instance === this) {
            instance = null
        }
        super.onDestroy()
    }

    private fun expelAndLaunchLockout(
        packageName: String,
        appLabel: String,
        lockedUntilEpochMs: Long
    ) {
        try {
            performGlobalAction(GLOBAL_ACTION_HOME)
        } catch (_: Throwable) {
            // Proceed to launch lockout activity even if global action fails.
        }

        val lockoutIntent = BlockerPreferences.buildLockoutIntent(
            context = this,
            packageName = packageName,
            appLabel = appLabel,
            lockedUntilEpochMs = lockedUntilEpochMs
        )

        mainHandler.postDelayed({
            try {
                startActivity(lockoutIntent)
            } catch (_: Throwable) {
                // Swallow ActivityNotFound / background restrictions safely.
            }
        }, HOME_TRANSITION_DELAY_MS)
    }

    private fun isSystemOverlayPackage(pkg: String): Boolean {
        return pkg == "com.android.systemui" ||
            pkg == "android" ||
            pkg == "com.google.android.inputmethod.latin"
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
        private const val DEBOUNCE_MS = 1_500L
        private const val HOME_TRANSITION_DELAY_MS = 140L

        @Volatile
        var isServiceRunning: Boolean = false
            private set

        @Volatile
        var currentForegroundPackage: String? = null
            private set

        @Volatile
        private var instance: BlockerAccessibilityService? = null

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
            lockedUntilEpochMs: Long
        ) {
            val activeService = instance
            if (activeService != null) {
                activeService.mainHandler.post {
                    activeService.expelAndLaunchLockout(
                        packageName = packageName,
                        appLabel = appLabel,
                        lockedUntilEpochMs = lockedUntilEpochMs
                    )
                }
                return
            }

            try {
                val intent = BlockerPreferences.buildLockoutIntent(
                    context = context,
                    packageName = packageName,
                    appLabel = appLabel,
                    lockedUntilEpochMs = lockedUntilEpochMs
                )
                context.applicationContext.startActivity(intent)
            } catch (_: Throwable) {
                // Safe fallback if background activity launch is restricted without accessibility.
            }
        }
    }
}
