package com.perdonporpasarme.perdon_por_pasarme

import android.app.ActivityOptions
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import kotlin.math.ceil

/**
 * Full-screen native TYPE_APPLICATION_OVERLAY blocking shield running in the :blocker process.
 *
 * Guarantees immediate, unbypassable blocking on Android 8–16 (including Xiaomi MIUI / HyperOS
 * and Android 14–16 Background Activity Launch restrictions) even when MainActivity has been
 * swiped away from Recents.
 */
object BlockerOverlayManager {

    private const val EXIT_DISMISS_DELAY_MS = 600L
    private const val CTA_SAFETY_TIMEOUT_MS = 3_000L

    private val mainHandler = Handler(Looper.getMainLooper())
    private val stateLock = Any()

    private var overlayView: View? = null
    private var activeWindowManager: WindowManager? = null
    private var currentBlockedPackage: String? = null

    fun isShowing(): Boolean = synchronized(stateLock) { overlayView != null }

    fun isShowingFor(packageName: String): Boolean = synchronized(stateLock) {
        overlayView != null && currentBlockedPackage == packageName
    }

    /**
     * Shows the shield immediately when called on the main thread (no extra Handler hop), so it
     * covers the blocked app as early as possible. Returns false only when the overlay cannot be
     * drawn (missing SYSTEM_ALERT_WINDOW or WindowManager failure), so callers can fall back.
     */
    fun showNow(
        context: Context,
        packageName: String,
        appLabel: String,
        lockedUntilEpochMs: Long,
        isQuotaReachedNotice: Boolean,
        onDismissToHome: (() -> Unit)? = null
    ): Boolean {
        val appContext = context.applicationContext
        if (!canDrawOverlays(appContext)) return false
        if (Looper.myLooper() == Looper.getMainLooper()) {
            return showOnMainThread(
                context = appContext,
                packageName = packageName,
                appLabel = appLabel,
                lockedUntilEpochMs = lockedUntilEpochMs,
                isQuotaReachedNotice = isQuotaReachedNotice,
                onDismissToHome = onDismissToHome
            )
        }
        show(
            context = appContext,
            packageName = packageName,
            appLabel = appLabel,
            lockedUntilEpochMs = lockedUntilEpochMs,
            isQuotaReachedNotice = isQuotaReachedNotice,
            onDismissToHome = onDismissToHome
        )
        return true
    }

    fun show(
        context: Context,
        packageName: String,
        appLabel: String,
        lockedUntilEpochMs: Long,
        isQuotaReachedNotice: Boolean,
        onDismissToHome: (() -> Unit)? = null
    ) {
        val appContext = context.applicationContext
        if (!canDrawOverlays(appContext)) return

        mainHandler.post {
            showOnMainThread(
                context = appContext,
                packageName = packageName,
                appLabel = appLabel,
                lockedUntilEpochMs = lockedUntilEpochMs,
                isQuotaReachedNotice = isQuotaReachedNotice,
                onDismissToHome = onDismissToHome
            )
        }
    }

    fun dismiss(context: Context? = null) {
        mainHandler.post {
            dismissOnMainThread(context?.applicationContext)
        }
    }

    fun launchLockoutActivityCompat(
        context: Context,
        packageName: String,
        appLabel: String,
        lockedUntilEpochMs: Long,
        isQuotaReachedNotice: Boolean
    ): Boolean {
        val appContext = context.applicationContext
        val lockoutIntent = BlockerPreferences.buildLockoutIntent(
            context = appContext,
            packageName = packageName,
            appLabel = appLabel,
            lockedUntilEpochMs = lockedUntilEpochMs,
            isQuotaReachedNotice = isQuotaReachedNotice
        )

        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                val requestCode = (packageName.hashCode() and 0x7FFF) + 5100
                val pendingIntent = PendingIntent.getActivity(
                    appContext,
                    requestCode,
                    lockoutIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                val options = ActivityOptions.makeBasic()
                    .setPendingIntentBackgroundActivityStartMode(
                        ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED
                    )
                    .toBundle()
                pendingIntent.send(appContext, 0, null, null, null, null, options)
            } else {
                appContext.startActivity(lockoutIntent)
            }
            true
        } catch (_: Throwable) {
            try {
                appContext.startActivity(lockoutIntent)
                true
            } catch (_: Throwable) {
                false
            }
        }
    }

    private fun canDrawOverlays(context: Context): Boolean {
        return try {
            Settings.canDrawOverlays(context)
        } catch (_: Throwable) {
            false
        }
    }

    private fun showOnMainThread(
        context: Context,
        packageName: String,
        appLabel: String,
        lockedUntilEpochMs: Long,
        isQuotaReachedNotice: Boolean,
        onDismissToHome: (() -> Unit)?
    ): Boolean {
        synchronized(stateLock) {
            if (overlayView != null && currentBlockedPackage == packageName) {
                return true
            }
            dismissLocked(context)

            val wm = context.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
                ?: return false
            val view = buildShieldView(
                context = context,
                packageName = packageName,
                appLabel = appLabel,
                lockedUntilEpochMs = lockedUntilEpochMs,
                isQuotaReachedNotice = isQuotaReachedNotice,
                onDismissToHome = onDismissToHome
            )

            val layoutType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            }

            val params = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.MATCH_PARENT,
                layoutType,
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS or
                    WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH,
                PixelFormat.TRANSLUCENT
            ).apply {
                gravity = Gravity.CENTER
            }

            try {
                wm.addView(view, params)
                overlayView = view
                activeWindowManager = wm
                currentBlockedPackage = packageName
                return true
            } catch (_: Throwable) {
                overlayView = null
                activeWindowManager = null
                currentBlockedPackage = null
                return false
            }
        }
    }

    /**
     * Leaves the blocked app safely: Home first, shield removed afterwards. The launcher
     * accessibility event normally dismisses it; the delayed dismiss is only a safety net so the
     * blocked app is never revealed during the Home transition.
     */
    private fun exitToHome(context: Context, onDismissToHome: (() -> Unit)?) {
        if (onDismissToHome != null) {
            onDismissToHome()
        } else {
            launchHomeIntent(context)
        }
        mainHandler.postDelayed({ dismiss(context) }, EXIT_DISMISS_DELAY_MS)
    }

    private fun launchHomeIntent(context: Context) {
        try {
            val home = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(home)
        } catch (_: Throwable) {
            // Ignore: the overlay stays until the user navigates away.
        }
    }

    private fun dismissOnMainThread(context: Context?) {
        synchronized(stateLock) {
            dismissLocked(context)
        }
    }

    private fun dismissLocked(context: Context?) {
        val view = overlayView ?: return
        val wm = activeWindowManager
            ?: (context?.getSystemService(Context.WINDOW_SERVICE) as? WindowManager)
        try {
            wm?.removeViewImmediate(view)
        } catch (_: Throwable) {
            try {
                wm?.removeView(view)
            } catch (_: Throwable) {
                // Ignore if already detached.
            }
        } finally {
            overlayView = null
            activeWindowManager = null
            currentBlockedPackage = null
        }
    }

    private fun buildShieldView(
        context: Context,
        packageName: String,
        appLabel: String,
        lockedUntilEpochMs: Long,
        isQuotaReachedNotice: Boolean,
        onDismissToHome: (() -> Unit)?
    ): View {
        val density = context.resources.displayMetrics.density
        fun dp(value: Int): Int = (value * density).toInt()

        val root = object : FrameLayout(context) {
            override fun dispatchKeyEvent(event: KeyEvent?): Boolean {
                if (event?.keyCode == KeyEvent.KEYCODE_BACK && event.action == KeyEvent.ACTION_UP) {
                    exitToHome(context, onDismissToHome)
                    return true
                }
                return super.dispatchKeyEvent(event)
            }
        }.apply {
            setBackgroundColor(Color.parseColor("#F50A0A0C"))
            isClickable = true
            isFocusable = true
            isFocusableInTouchMode = true
            setPadding(dp(24), dp(48), dp(24), dp(48))
        }

        val card = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(28), dp(24), dp(24))
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(28).toFloat()
                setColor(Color.parseColor("#16161A"))
                setStroke(dp(1), Color.parseColor("#2EFFFFFF"))
            }
        }

        // Status pill (Vermilion REC accent)
        val badgeText = if (isQuotaReachedNotice) {
            context.getString(R.string.overlay_badge_quota)
        } else {
            context.getString(R.string.overlay_badge_locked)
        }
        val badge = TextView(context).apply {
            text = badgeText
            setTextColor(Color.parseColor("#FF453A"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            letterSpacing = 0.08f
            setPadding(dp(14), dp(6), dp(14), dp(6))
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(999).toFloat()
                setColor(Color.parseColor("#24FF453A"))
                setStroke(dp(1), Color.parseColor("#55FF453A"))
            }
        }
        card.addView(
            badge,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                bottomMargin = dp(20)
            }
        )

        // Title
        val title = TextView(context).apply {
            text = context.getString(R.string.overlay_title_blocked, appLabel)
            setTextColor(Color.parseColor("#F5F5F7"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            gravity = Gravity.CENTER
        }
        card.addView(
            title,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                bottomMargin = dp(10)
            }
        )

        // Subtitle with dynamic remaining days
        val remainingMs = (lockedUntilEpochMs - System.currentTimeMillis()).coerceAtLeast(0L)
        val remainingDays = ceil(remainingMs.toDouble() / BlockerPreferences.MS_PER_DAY.toDouble())
            .toInt()
            .coerceAtLeast(1)
        val subtitleText = if (remainingDays == 1) {
            context.getString(R.string.overlay_subtitle_one_day)
        } else {
            context.getString(R.string.overlay_subtitle_days, remainingDays)
        }
        val subtitle = TextView(context).apply {
            text = subtitleText
            setTextColor(Color.parseColor("#E0F5F5F7"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            gravity = Gravity.CENTER
            setLineSpacing(dp(3).toFloat(), 1f)
        }
        card.addView(
            subtitle,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                bottomMargin = dp(26)
            }
        )

        // Primary CTA pill (real user tap -> always allowed by MIUI & Android 14–16!)
        val ctaLabel = if (isQuotaReachedNotice) {
            context.getString(R.string.overlay_cta_quota)
        } else {
            context.getString(R.string.overlay_cta_apology)
        }
        val primaryButton = TextView(context).apply {
            text = ctaLabel
            setTextColor(Color.parseColor("#0A0A0C"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(dp(20), dp(14), dp(20), dp(14))
            isClickable = true
            isFocusable = true
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(999).toFloat()
                setColor(Color.parseColor("#F5F5F7"))
            }
            setOnClickListener {
                val launched = launchLockoutActivityCompat(
                    context = context,
                    packageName = packageName,
                    appLabel = appLabel,
                    lockedUntilEpochMs = lockedUntilEpochMs,
                    isQuotaReachedNotice = isQuotaReachedNotice
                )
                if (!launched) return@setOnClickListener
                // The shield is removed by MainActivity.onResume / its accessibility event, i.e.
                // only once the app is really in front. Safety net if the launch never shows up.
                mainHandler.postDelayed({
                    if (isShowingFor(packageName)) {
                        exitToHome(context, onDismissToHome)
                    }
                }, CTA_SAFETY_TIMEOUT_MS)
            }
        }
        card.addView(
            primaryButton,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                bottomMargin = dp(12)
            }
        )

        // Secondary exit to Home button so overlay can never trap the user
        val secondaryButton = TextView(context).apply {
            text = context.getString(R.string.overlay_cta_home)
            setTextColor(Color.parseColor("#B8F5F5F7"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.NORMAL)
            gravity = Gravity.CENTER
            setPadding(dp(16), dp(10), dp(16), dp(10))
            isClickable = true
            isFocusable = true
            setOnClickListener {
                exitToHome(context, onDismissToHome)
            }
        }
        card.addView(
            secondaryButton,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        root.addView(
            card,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.CENTER
            )
        )
        return root
    }
}
