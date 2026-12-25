package com.hardalarm.hard_alarm

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject

class AlarmReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_TRIGGER_ALARM = "com.hardalarm.hard_alarm.TRIGGER_ALARM"
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_TRIGGER_ALARM -> {
                val rawJson = intent.getStringExtra("alarm_json")
                val alarmId = intent.getIntExtra("alarm_id", -1)
                val alarm = try {
                    if (!rawJson.isNullOrEmpty()) {
                        AlarmRecord.fromJson(JSONObject(rawJson))
                    } else {
                        AlarmScheduler.findAlarm(context, alarmId)
                    }
                } catch (_: Exception) {
                    AlarmScheduler.findAlarm(context, alarmId)
                }

                if (alarm != null) {
                    if (alarm.days.isNotEmpty()) {
                        // Schedule next repeat occurrence immediately
                        AlarmScheduler.scheduleAlarm(context, alarm)
                    } else {
                        AlarmScheduler.disableOneShotAlarm(context, alarm.id)
                    }

                    val serviceIntent = Intent(context, AlarmService::class.java).apply {
                        action = AlarmService.ACTION_START_ALARM
                        putExtra("alarm_json", alarm.toJson().toString())
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        context.startForegroundService(serviceIntent)
                    } else {
                        context.startService(serviceIntent)
                    }
                }
            }

            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "android.intent.action.QUICKBOOT_POWERON",
            -> {
                AlarmScheduler.rescheduleAll(context)
            }
        }
    }
}
