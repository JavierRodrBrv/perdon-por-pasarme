package com.perdonporpasarme.perdon_por_pasarme

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.PowerManager
import android.os.Process
import java.io.ByteArrayOutputStream
import java.util.Calendar
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap

object AppUsageHelper {

    private val iconCache = ConcurrentHashMap<String, ByteArray>()
    private const val ICON_SIZE_PX = 96

    private const val EVENT_ACTIVITY_RESUMED = 1 // UsageEvents.Event.ACTIVITY_RESUMED / MOVE_TO_FOREGROUND
    private const val EVENT_ACTIVITY_PAUSED = 2 // UsageEvents.Event.ACTIVITY_PAUSED / MOVE_TO_BACKGROUND
    private const val EVENT_SCREEN_NON_INTERACTIVE = 16 // UsageEvents.Event.SCREEN_NON_INTERACTIVE
    private const val EVENT_KEYGUARD_SHOWN = 17 // UsageEvents.Event.KEYGUARD_SHOWN
    private const val EVENT_ACTIVITY_STOPPED = 23 // UsageEvents.Event.ACTIVITY_STOPPED

    fun hasUsageStatsPermission(context: Context): Boolean {
        return try {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager
                ?: return false
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                @Suppress("DEPRECATION")
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            }
            mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Throwable) {
            false
        }
    }

    fun getInstalledLaunchableApps(context: Context): List<Map<String, Any?>> {
        return try {
            val pm = context.packageManager ?: return emptyList()
            val launcherIntent = Intent(Intent.ACTION_MAIN, null).apply {
                addCategory(Intent.CATEGORY_LAUNCHER)
            }
            val resolveInfos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.queryIntentActivities(
                    launcherIntent,
                    PackageManager.ResolveInfoFlags.of(0L)
                )
            } else {
                @Suppress("DEPRECATION")
                pm.queryIntentActivities(launcherIntent, 0)
            }

            val ownPackage = context.packageName
            val seenPackages = HashSet<String>()
            val apps = ArrayList<Map<String, Any?>>()

            for (resolveInfo in resolveInfos) {
                val activityInfo = resolveInfo.activityInfo ?: continue
                val pkg = activityInfo.packageName ?: continue
                if (pkg.isBlank() || pkg == ownPackage || !seenPackages.add(pkg)) continue

                val label = try {
                    resolveInfo.loadLabel(pm).toString().trim().ifEmpty { pkg }
                } catch (_: Throwable) {
                    pkg
                }
                val iconBytes = getOrRenderIcon(pm, pkg) {
                    resolveInfo.loadIcon(pm)
                }
                apps.add(
                    mapOf(
                        "packageName" to pkg,
                        "appLabel" to label,
                        "iconBytes" to iconBytes
                    )
                )
            }

            val locale = Locale.getDefault()
            apps.sortWith(
                compareBy<Map<String, Any?>>(
                    { (it["appLabel"] as? String ?: "").lowercase(locale) },
                    { it["packageName"] as? String ?: "" }
                )
            )
            apps
        } catch (_: Throwable) {
            emptyList()
        }
    }

    private fun getOrRenderIcon(
        pm: PackageManager,
        packageName: String,
        loader: () -> Drawable
    ): ByteArray? {
        iconCache[packageName]?.let { return it }
        return try {
            val drawable = try {
                loader()
            } catch (_: Throwable) {
                pm.getApplicationIcon(packageName)
            }
            val bitmap = drawableToBitmap(drawable, ICON_SIZE_PX)
            val stream = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 90, stream)
            val bytes = stream.toByteArray()
            if (bytes.isNotEmpty()) {
                iconCache[packageName] = bytes
                bytes
            } else {
                null
            }
        } catch (_: Throwable) {
            null
        }
    }

    private fun drawableToBitmap(drawable: Drawable, sizePx: Int): Bitmap {
        if (drawable is BitmapDrawable && drawable.bitmap != null) {
            val source = drawable.bitmap
            if (source.width == sizePx && source.height == sizePx) {
                return source
            }
            return Bitmap.createScaledBitmap(source, sizePx, sizePx, true)
        }
        val bitmap = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, canvas.width, canvas.height)
        drawable.draw(canvas)
        return bitmap
    }

    fun getTodayUsageMinutes(
        context: Context,
        packageNames: List<String>,
        activeForegroundPackage: String? = null,
        activeForegroundSinceMs: Long = 0L
    ): Map<String, Int> {
        val result = HashMap<String, Int>(packageNames.size)
        for (pkg in packageNames) {
            if (pkg.isNotBlank()) {
                result[pkg] = 0
            }
        }
        if (result.isEmpty() || !hasUsageStatsPermission(context)) {
            return result
        }

        return try {
            val usageStatsManager =
                context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
                    ?: return result

            val now = System.currentTimeMillis()
            val startOfDay = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }.timeInMillis

            if (now <= startOfDay) return result

            val targetPackages = result.keys
            val totalMsByPackage = HashMap<String, Long>(targetPackages.size)
            val activeStartByPackage = HashMap<String, Long>()
            val seenEventForPackage = HashSet<String>()

            val usageEvents = usageStatsManager.queryEvents(startOfDay, now)
            val event = UsageEvents.Event()

            while (usageEvents != null && usageEvents.hasNextEvent()) {
                usageEvents.getNextEvent(event)
                val eventPkg = event.packageName
                val timestamp = event.timeStamp

                when (event.eventType) {
                    EVENT_ACTIVITY_RESUMED -> {
                        // Close any other tracked package that was left open without a pause event.
                        val iterator = activeStartByPackage.entries.iterator()
                        while (iterator.hasNext()) {
                            val entry = iterator.next()
                            if (entry.key != eventPkg) {
                                if (timestamp > entry.value) {
                                    totalMsByPackage[entry.key] =
                                        (totalMsByPackage[entry.key] ?: 0L) + (timestamp - entry.value)
                                }
                                iterator.remove()
                            }
                        }
                        if (eventPkg != null && eventPkg in targetPackages) {
                            seenEventForPackage.add(eventPkg)
                            if (!activeStartByPackage.containsKey(eventPkg)) {
                                activeStartByPackage[eventPkg] = timestamp
                            }
                        }
                    }

                    EVENT_ACTIVITY_PAUSED, EVENT_ACTIVITY_STOPPED -> {
                        if (eventPkg != null && eventPkg in targetPackages) {
                            val start = activeStartByPackage.remove(eventPkg)
                            if (start != null && timestamp > start) {
                                totalMsByPackage[eventPkg] =
                                    (totalMsByPackage[eventPkg] ?: 0L) + (timestamp - start)
                            } else if (start == null && !seenEventForPackage.contains(eventPkg)) {
                                // App was already open crossing midnight.
                                if (timestamp > startOfDay) {
                                    totalMsByPackage[eventPkg] =
                                        (totalMsByPackage[eventPkg] ?: 0L) + (timestamp - startOfDay)
                                }
                            }
                            seenEventForPackage.add(eventPkg)
                        }
                    }

                    EVENT_SCREEN_NON_INTERACTIVE, EVENT_KEYGUARD_SHOWN -> {
                        for ((pkg, start) in activeStartByPackage) {
                            if (timestamp > start) {
                                totalMsByPackage[pkg] =
                                    (totalMsByPackage[pkg] ?: 0L) + (timestamp - start)
                            }
                        }
                        activeStartByPackage.clear()
                    }
                }
            }

            // Include ongoing foreground session if the screen is currently interactive.
            val powerManager = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            val isInteractive = powerManager?.isInteractive ?: true
            if (isInteractive) {
                for ((pkg, start) in activeStartByPackage) {
                    if (now > start) {
                        totalMsByPackage[pkg] =
                            (totalMsByPackage[pkg] ?: 0L) + (now - start)
                    }
                }
                // Fallback when OEM UsageEvents lags or omits the active resume event.
                if (!activeForegroundPackage.isNullOrBlank() &&
                    activeForegroundPackage in targetPackages &&
                    !activeStartByPackage.containsKey(activeForegroundPackage) &&
                    activeForegroundSinceMs > 0L &&
                    now > activeForegroundSinceMs
                ) {
                    val effectiveStart = maxOf(activeForegroundSinceMs, startOfDay)
                    totalMsByPackage[activeForegroundPackage] =
                        (totalMsByPackage[activeForegroundPackage] ?: 0L) + (now - effectiveStart)
                }
            }

            for (pkg in targetPackages) {
                val totalMs = totalMsByPackage[pkg] ?: 0L
                result[pkg] = (totalMs / 60_000L).toInt().coerceAtLeast(0)
            }
            result
        } catch (_: Throwable) {
            result
        }
    }

    fun getCurrentForegroundPackage(context: Context): String? {
        if (!hasUsageStatsPermission(context)) return null
        return try {
            val powerManager = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            if (powerManager != null && !powerManager.isInteractive) return null

            val usageStatsManager =
                context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
                    ?: return null
            val now = System.currentTimeMillis()
            val windowStart = (now - 5 * 60_000L).coerceAtLeast(0L)
            val events = usageStatsManager.queryEvents(windowStart, now) ?: return null
            val event = UsageEvents.Event()
            var latestForeground: String? = null

            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                when (event.eventType) {
                    EVENT_ACTIVITY_RESUMED -> {
                        val pkg = event.packageName
                        if (!pkg.isNullOrBlank()) {
                            latestForeground = pkg
                        }
                    }

                    EVENT_ACTIVITY_PAUSED, EVENT_ACTIVITY_STOPPED -> {
                        if (event.packageName == latestForeground) {
                            latestForeground = null
                        }
                    }

                    EVENT_SCREEN_NON_INTERACTIVE, EVENT_KEYGUARD_SHOWN -> {
                        latestForeground = null
                    }
                }
            }
            latestForeground
        } catch (_: Throwable) {
            null
        }
    }
}
