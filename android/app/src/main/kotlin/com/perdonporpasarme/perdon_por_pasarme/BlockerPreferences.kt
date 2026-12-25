package com.perdonporpasarme.perdon_por_pasarme

import android.content.Context
import android.content.Intent
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.Calendar

data class NativeBlockRule(
    val packageName: String,
    val appLabel: String,
    val dailyLimitMinutes: Int,
    val punishmentDays: Int,
    val lockedUntilEpochMs: Long?
)

object BlockerPreferences {
    const val PREFS_NAME = "perdon_blocker_prefs"
    private const val KEY_RULES_JSON = "rules_json"
    private const val RULES_FILE_NAME = "perdon_blocker_rules.json"
    private const val WARNINGS_FILE_NAME = "perdon_blocker_warnings.json"

    const val EXTRA_LOCKOUT_PACKAGE = "com.perdonporpasarme.EXTRA_LOCKOUT_PACKAGE"
    const val EXTRA_LOCKOUT_LABEL = "com.perdonporpasarme.EXTRA_LOCKOUT_LABEL"
    const val EXTRA_LOCKED_UNTIL = "com.perdonporpasarme.EXTRA_LOCKED_UNTIL"
    const val EXTRA_QUOTA_NOTICE = "com.perdonporpasarme.EXTRA_QUOTA_NOTICE"

    const val MS_PER_DAY = 86_400_000L
    const val GRACE_PERIOD_MINUTES = 1
    const val GRACE_PERIOD_MS = 60_000L

    private const val RULES_CACHE_MAX_AGE_MS = 3_000L

    private val lock = Any()

    // In-memory rules cache so the AccessibilityService can decide on frame 1 without disk I/O.
    // Invalidated by file stamp (cross-process writes from MainActivity) and a short max age.
    private var cachedRules: List<NativeBlockRule>? = null
    private var cachedRulesStamp: String? = null
    private var cachedRulesAtMs: Long = 0L

    private fun rulesFile(context: Context): File =
        File(context.applicationContext.filesDir, RULES_FILE_NAME)

    private fun warningsFile(context: Context): File =
        File(context.applicationContext.filesDir, WARNINGS_FILE_NAME)

    private fun dayKeyFor(nowMs: Long): String {
        val cal = Calendar.getInstance().apply { timeInMillis = nowMs }
        val year = cal.get(Calendar.YEAR)
        val month = cal.get(Calendar.MONTH) + 1
        val day = cal.get(Calendar.DAY_OF_MONTH)
        return "$year-$month-$day"
    }

    fun getWarnedAtTodayMs(
        context: Context,
        packageName: String,
        nowMs: Long = System.currentTimeMillis()
    ): Long? {
        synchronized(lock) {
            return try {
                val file = warningsFile(context)
                if (!file.exists()) return null
                val obj = JSONObject(file.readText(Charsets.UTF_8))
                val entry = obj.optJSONObject(packageName) ?: return null
                if (entry.optString("day", "") != dayKeyFor(nowMs)) return null
                entry.optLong("warnedAtMs", 0L).takeIf { it > 0L }
            } catch (_: Throwable) {
                null
            }
        }
    }

    fun markWarnedToday(
        context: Context,
        packageName: String,
        nowMs: Long = System.currentTimeMillis()
    ) {
        synchronized(lock) {
            try {
                val today = dayKeyFor(nowMs)
                val file = warningsFile(context)
                val obj = if (file.exists()) {
                    try {
                        JSONObject(file.readText(Charsets.UTF_8))
                    } catch (_: Throwable) {
                        JSONObject()
                    }
                } else {
                    JSONObject()
                }
                val entry = JSONObject().apply {
                    put("day", today)
                    put("warnedAtMs", nowMs)
                }
                obj.put(packageName, entry)
                val temp = File(file.parentFile, "$WARNINGS_FILE_NAME.tmp")
                temp.writeText(obj.toString(), Charsets.UTF_8)
                if (!temp.renameTo(file)) {
                    file.writeText(obj.toString(), Charsets.UTF_8)
                    temp.delete()
                }
            } catch (_: Throwable) {
                // Ignore warning persistence failures safely.
            }
        }
    }

    fun saveRules(context: Context, rules: List<NativeBlockRule>) {
        synchronized(lock) {
            try {
                val now = System.currentTimeMillis()
                val activeExistingLockouts = HashMap<String, Long>()
                for (existing in loadRules(context)) {
                    val lockedUntil = existing.lockedUntilEpochMs
                    if (lockedUntil != null && lockedUntil > now) {
                        activeExistingLockouts[existing.packageName] = lockedUntil
                    }
                }

                val array = JSONArray()
                for (rule in rules) {
                    val existingLock = activeExistingLockouts[rule.packageName]
                    val incomingLock = rule.lockedUntilEpochMs
                    val effectiveLock = when {
                        existingLock != null && incomingLock != null ->
                            maxOf(existingLock, incomingLock)
                        existingLock != null -> existingLock
                        else -> incomingLock
                    }

                    val obj = JSONObject().apply {
                        put("packageName", rule.packageName)
                        put("appLabel", rule.appLabel)
                        put("dailyLimitMinutes", rule.dailyLimitMinutes)
                        put("punishmentDays", rule.punishmentDays)
                        if (effectiveLock != null && effectiveLock > 0L) {
                            put("lockedUntilEpochMs", effectiveLock)
                        } else {
                            put("lockedUntilEpochMs", JSONObject.NULL)
                        }
                    }
                    array.put(obj)
                }
                val json = array.toString()
                cachedRules = null
                val target = rulesFile(context)
                val temp = File(target.parentFile, "$RULES_FILE_NAME.tmp")
                temp.writeText(json, Charsets.UTF_8)
                if (!temp.renameTo(target)) {
                    target.writeText(json, Charsets.UTF_8)
                    temp.delete()
                }
            } catch (_: Throwable) {
                // Ignore storage failures during locked/direct-boot states
            }
        }
    }

    fun loadRules(context: Context): List<NativeBlockRule> {
        synchronized(lock) {
            return try {
                val file = rulesFile(context)
                val nowMs = System.currentTimeMillis()
                val stamp = if (file.exists()) "${file.lastModified()}:${file.length()}" else "none"
                val cached = cachedRules
                if (cached != null &&
                    stamp == cachedRulesStamp &&
                    (nowMs - cachedRulesAtMs) < RULES_CACHE_MAX_AGE_MS
                ) {
                    return cached
                }
                val raw = if (file.exists()) {
                    file.readText(Charsets.UTF_8)
                } else {
                    context.applicationContext
                        .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        .getString(KEY_RULES_JSON, null)
                } ?: return emptyList()

                val array = JSONArray(raw)
                val result = ArrayList<NativeBlockRule>(array.length())
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    val pkg = obj.optString("packageName", "").trim()
                    if (pkg.isEmpty()) continue
                    val label = obj.optString("appLabel", pkg).ifBlank { pkg }
                    val limitMinutes = obj.optInt("dailyLimitMinutes", 0).coerceAtLeast(0)
                    val punishmentDays = obj.optInt("punishmentDays", 1).coerceAtLeast(1)
                    val lockedUntil = if (!obj.isNull("lockedUntilEpochMs")) {
                        obj.optLong("lockedUntilEpochMs", 0L).takeIf { it > 0L }
                    } else {
                        null
                    }
                    result.add(
                        NativeBlockRule(
                            packageName = pkg,
                            appLabel = label,
                            dailyLimitMinutes = limitMinutes,
                            punishmentDays = punishmentDays,
                            lockedUntilEpochMs = lockedUntil
                        )
                    )
                }
                cachedRules = result
                cachedRulesStamp = stamp
                cachedRulesAtMs = nowMs
                result
            } catch (_: Throwable) {
                emptyList()
            }
        }
    }

    fun hasRules(context: Context): Boolean = loadRules(context).isNotEmpty()

    fun findActiveLockout(
        context: Context,
        packageName: String,
        nowMs: Long = System.currentTimeMillis()
    ): NativeBlockRule? {
        if (packageName.isBlank()) return null
        return loadRules(context).firstOrNull { rule ->
            rule.packageName == packageName && (rule.lockedUntilEpochMs ?: 0L) > nowMs
        }
    }

    fun getActiveLockedMap(
        context: Context,
        nowMs: Long = System.currentTimeMillis()
    ): Map<String, Long> {
        val result = HashMap<String, Long>()
        for (rule in loadRules(context)) {
            val lockedUntil = rule.lockedUntilEpochMs
            if (lockedUntil != null && lockedUntil > nowMs) {
                result[rule.packageName] = lockedUntil
            }
        }
        return result
    }

    fun lockApp(
        context: Context,
        packageName: String,
        lockedUntilEpochMs: Long
    ): NativeBlockRule? {
        synchronized(lock) {
            val current = loadRules(context)
            var updatedRule: NativeBlockRule? = null
            val next = current.map { rule ->
                if (rule.packageName == packageName) {
                    val locked = rule.copy(lockedUntilEpochMs = lockedUntilEpochMs)
                    updatedRule = locked
                    locked
                } else {
                    rule
                }
            }
            if (updatedRule != null) {
                saveRules(context, next)
            }
            return updatedRule
        }
    }

    fun buildLockoutIntent(
        context: Context,
        packageName: String,
        appLabel: String,
        lockedUntilEpochMs: Long,
        isQuotaReachedNotice: Boolean = false
    ): Intent {
        return Intent(context.applicationContext, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
            putExtra(EXTRA_LOCKOUT_PACKAGE, packageName)
            putExtra(EXTRA_LOCKOUT_LABEL, appLabel)
            putExtra(EXTRA_LOCKED_UNTIL, lockedUntilEpochMs)
            putExtra(EXTRA_QUOTA_NOTICE, isQuotaReachedNotice)
        }
    }
}
