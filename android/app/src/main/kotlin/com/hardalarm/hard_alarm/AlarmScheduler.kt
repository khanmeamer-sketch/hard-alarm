package com.hardalarm.hard_alarm

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

data class AlarmRecord(
    val id: Int,
    val hour: Int,
    val minute: Int,
    val label: String,
    val days: List<Int>, // 1=Mon..7=Sun
    val enabled: Boolean,
    val strictMode: Boolean,
    val maxVolume: Boolean,
    val vibrate: Boolean,
    val holdSeconds: Int,
) {
    fun toJson(): JSONObject {
        val daysArr = JSONArray()
        days.forEach { daysArr.put(it) }
        return JSONObject().apply {
            put("id", id)
            put("hour", hour)
            put("minute", minute)
            put("label", label)
            put("days", daysArr)
            put("enabled", enabled)
            put("strictMode", strictMode)
            put("maxVolume", maxVolume)
            put("vibrate", vibrate)
            put("holdSeconds", holdSeconds)
        }
    }

    fun toMap(): HashMap<String, Any> {
        return hashMapOf(
            "id" to id,
            "hour" to hour,
            "minute" to minute,
            "label" to label,
            "days" to ArrayList(days),
            "enabled" to enabled,
            "strictMode" to strictMode,
            "maxVolume" to maxVolume,
            "vibrate" to vibrate,
            "holdSeconds" to holdSeconds,
        )
    }

    companion object {
        fun fromJson(obj: JSONObject): AlarmRecord {
            val daysList = mutableListOf<Int>()
            val rawDays = obj.optJSONArray("days")
            if (rawDays != null) {
                for (i in 0 until rawDays.length()) {
                    daysList.add(rawDays.optInt(i))
                }
            }
            return AlarmRecord(
                id = obj.optInt("id"),
                hour = obj.optInt("hour", 7),
                minute = obj.optInt("minute", 0),
                label = obj.optString("label", "Wake Up!"),
                days = daysList,
                enabled = obj.optBoolean("enabled", true),
                strictMode = obj.optBoolean("strictMode", true),
                maxVolume = obj.optBoolean("maxVolume", true),
                vibrate = obj.optBoolean("vibrate", true),
                holdSeconds = obj.optInt("holdSeconds", 10),
            )
        }

        fun fromMap(map: Map<*, *>): AlarmRecord {
            val rawDays = map["days"] as? List<*> ?: emptyList<Any>()
            val daysList = rawDays.mapNotNull { (it as? Number)?.toInt() }
            return AlarmRecord(
                id = (map["id"] as? Number)?.toInt() ?: 1,
                hour = (map["hour"] as? Number)?.toInt() ?: 7,
                minute = (map["minute"] as? Number)?.toInt() ?: 0,
                label = (map["label"] as? String) ?: "Wake Up!",
                days = daysList,
                enabled = (map["enabled"] as? Boolean) ?: true,
                strictMode = (map["strictMode"] as? Boolean) ?: true,
                maxVolume = (map["maxVolume"] as? Boolean) ?: true,
                vibrate = (map["vibrate"] as? Boolean) ?: true,
                holdSeconds = (map["holdSeconds"] as? Number)?.toInt() ?: 10,
            )
        }
    }
}

object AlarmScheduler {
    private const val PREFS_NAME = "hard_alarm_prefs"
    private const val KEY_ALARMS_JSON = "alarms_json"

    fun saveAlarmsJson(context: Context, json: String) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putString(KEY_ALARMS_JSON, json).apply()
    }

    fun loadAlarmsJson(context: Context): String {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getString(KEY_ALARMS_JSON, "[]") ?: "[]"
    }

    fun loadAlarms(context: Context): List<AlarmRecord> {
        return try {
            val arr = JSONArray(loadAlarmsJson(context))
            val list = mutableListOf<AlarmRecord>()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                list.add(AlarmRecord.fromJson(obj))
            }
            list
        } catch (_: Exception) {
            emptyList()
        }
    }

    fun findAlarm(context: Context, id: Int): AlarmRecord? {
        return loadAlarms(context).firstOrNull { it.id == id }
    }

    fun disableOneShotAlarm(context: Context, id: Int) {
        val alarms = loadAlarms(context).toMutableList()
        val idx = alarms.indexOfFirst { it.id == id }
        if (idx >= 0 && alarms[idx].days.isEmpty()) {
            alarms[idx] = alarms[idx].copy(enabled = false)
            val arr = JSONArray()
            alarms.forEach { arr.put(it.toJson()) }
            saveAlarmsJson(context, arr.toString())
        }
    }

    fun scheduleAlarm(context: Context, alarm: AlarmRecord) {
        if (!alarm.enabled) {
            cancelAlarm(context, alarm.id)
            return
        }

        val triggerAtMillis = computeNextTriggerMillis(alarm) ?: return
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        val triggerIntent = Intent(context, AlarmReceiver::class.java).apply {
            action = AlarmReceiver.ACTION_TRIGGER_ALARM
            putExtra("alarm_json", alarm.toJson().toString())
            putExtra("alarm_id", alarm.id)
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            alarm.id,
            triggerIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val showIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val showPendingIntent = PendingIntent.getActivity(
            context,
            alarm.id + 10000,
            showIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            val info = AlarmManager.AlarmClockInfo(triggerAtMillis, showPendingIntent)
            alarmManager.setAlarmClock(info, pendingIntent)
        } else {
            alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
        }
    }

    fun cancelAlarm(context: Context, id: Int) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            action = AlarmReceiver.ACTION_TRIGGER_ALARM
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        alarmManager.cancel(pendingIntent)
        pendingIntent.cancel()
    }

    fun rescheduleAll(context: Context) {
        val alarms = loadAlarms(context)
        for (alarm in alarms) {
            if (alarm.enabled) {
                scheduleAlarm(context, alarm)
            }
        }
    }

    private fun computeNextTriggerMillis(alarm: AlarmRecord): Long? {
        val now = Calendar.getInstance()
        val candidate = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, alarm.hour)
            set(Calendar.MINUTE, alarm.minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }

        if (alarm.days.isEmpty()) {
            if (!candidate.after(now)) {
                candidate.add(Calendar.DAY_OF_YEAR, 1)
            }
            return candidate.timeInMillis
        }

        for (i in 0..7) {
            val check = candidate.clone() as Calendar
            check.add(Calendar.DAY_OF_YEAR, i)
            val isoDay = calendarDayToIso(check.get(Calendar.DAY_OF_WEEK))
            if (alarm.days.contains(isoDay) && check.after(now)) {
                return check.timeInMillis
            }
        }
        return null
    }

    private fun calendarDayToIso(calDay: Int): Int {
        return when (calDay) {
            Calendar.MONDAY -> 1
            Calendar.TUESDAY -> 2
            Calendar.WEDNESDAY -> 3
            Calendar.THURSDAY -> 4
            Calendar.FRIDAY -> 5
            Calendar.SATURDAY -> 6
            Calendar.SUNDAY -> 7
            else -> 1
        }
    }
}
