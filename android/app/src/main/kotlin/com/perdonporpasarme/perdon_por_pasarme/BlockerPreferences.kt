package com.perdonporpasarme.perdon_por_pasarme

import android.content.Context
import android.content.Intent
import org.json.JSONArray
import org.json.JSONObject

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

    const val EXTRA_LOCKOUT_PACKAGE = "com.perdonporpasarme.EXTRA_LOCKOUT_PACKAGE"
    const val EXTRA_LOCKOUT_LABEL = "com.perdonporpasarme.EXTRA_LOCKOUT_LABEL"
    const val EXTRA_LOCKED_UNTIL = "com.perdonporpasarme.EXTRA_LOCKED_UNTIL"

    const val MS_PER_DAY = 86_400_000L

    private val lock = Any()

    fun saveRules(context: Context, rules: List<NativeBlockRule>) {
        synchronized(lock) {
            try {
                val array = JSONArray()
                for (rule in rules) {
                    val obj = JSONObject().apply {
                        put("packageName", rule.packageName)
                        put("appLabel", rule.appLabel)
                        put("dailyLimitMinutes", rule.dailyLimitMinutes)
                        put("punishmentDays", rule.punishmentDays)
                        if (rule.lockedUntilEpochMs != null && rule.lockedUntilEpochMs > 0L) {
                            put("lockedUntilEpochMs", rule.lockedUntilEpochMs)
                        } else {
                            put("lockedUntilEpochMs", JSONObject.NULL)
                        }
                    }
                    array.put(obj)
                }
                context.applicationContext
                    .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .edit()
                    .putString(KEY_RULES_JSON, array.toString())
                    .apply()
            } catch (_: Throwable) {
                // Ignore storage failures during locked/direct-boot states
            }
        }
    }

    fun loadRules(context: Context): List<NativeBlockRule> {
        synchronized(lock) {
            return try {
                val raw = context.applicationContext
                    .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .getString(KEY_RULES_JSON, null)
                    ?: return emptyList()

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
        lockedUntilEpochMs: Long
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
        }
    }
}
