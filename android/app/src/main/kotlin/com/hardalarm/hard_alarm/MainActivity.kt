package com.hardalarm.hard_alarm

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.view.KeyEvent
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.hardalarm.hard_alarm/alarms"
        private const val REQ_POST_NOTIFICATIONS = 2001

        private var methodChannel: MethodChannel? = null

        fun notifyAlarmRinging(alarm: AlarmRecord) {
            Handler(Looper.getMainLooper()).post {
                methodChannel?.invokeMethod("onAlarmRinging", alarm.toMap())
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyLockScreenFlags()
        handleIncomingIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        applyLockScreenFlags()
        handleIncomingIntent(intent)
    }

    private fun applyLockScreenFlags() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    private fun handleIncomingIntent(intent: Intent?) {
        val raw = intent?.getStringExtra("ringing_alarm_json")
        if (!raw.isNullOrEmpty()) {
            try {
                val alarm = AlarmRecord.fromJson(JSONObject(raw))
                notifyAlarmRinging(alarm)
            } catch (_: Exception) {
            }
        }
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        val active = AlarmService.activeAlarm
        // Block volume-down & back button while a strict alarm is ringing
        if (active != null && active.strictMode) {
            if (keyCode == KeyEvent.KEYCODE_VOLUME_DOWN ||
                keyCode == KeyEvent.KEYCODE_VOLUME_MUTE ||
                keyCode == KeyEvent.KEYCODE_BACK
            ) {
                return true
            }
        }
        return super.onKeyDown(keyCode, event)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "loadAlarms" -> {
                    result.success(AlarmScheduler.loadAlarmsJson(this))
                }

                "saveAlarms" -> {
                    val json = call.argument<String>("alarmsJson") ?: "[]"
                    AlarmScheduler.saveAlarmsJson(this, json)
                    result.success(true)
                }

                "scheduleAlarm" -> {
                    val args = call.arguments as? Map<*, *>
                    if (args != null) {
                        val alarm = AlarmRecord.fromMap(args)
                        AlarmScheduler.scheduleAlarm(this, alarm)
                        result.success(true)
                    } else {
                        result.error("INVALID_ARGS", "Alarm map required", null)
                    }
                }

                "cancelAlarm" -> {
                    val id = call.argument<Int>("id") ?: -1
                    if (id >= 0) {
                        AlarmScheduler.cancelAlarm(this, id)
                    }
                    result.success(true)
                }

                "stopRingingAlarm" -> {
                    val stopIntent = Intent(this, AlarmService::class.java).apply {
                        action = AlarmService.ACTION_STOP_ALARM
                    }
                    startService(stopIntent)
                    result.success(true)
                }

                "getActiveRingingAlarm" -> {
                    val active = AlarmService.activeAlarm
                    if (active != null) {
                        result.success(active.toMap())
                    } else {
                        result.success(null)
                    }
                }

                "triggerTestAlarm" -> {
                    val testAlarm = AlarmRecord(
                        id = 999999,
                        hour = 6,
                        minute = 30,
                        label = "Test Hard Alarm",
                        days = emptyList(),
                        enabled = true,
                        strictMode = true,
                        maxVolume = true,
                        vibrate = true,
                        holdSeconds = 5,
                    )
                    val serviceIntent = Intent(this, AlarmService::class.java).apply {
                        action = AlarmService.ACTION_START_ALARM
                        putExtra("alarm_json", testAlarm.toJson().toString())
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                    result.success(true)
                }

                "getPermissionsStatus" -> {
                    result.success(getPermissionsMap())
                }

                "requestNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                            REQ_POST_NOTIFICATIONS,
                        )
                    }
                    result.success(true)
                }

                "openExactAlarmSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                            data = Uri.parse("package:$packageName")
                        }
                        try {
                            startActivity(intent)
                        } catch (_: Exception) {
                        }
                    }
                    result.success(true)
                }

                "openBatteryOptimizationSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                            data = Uri.parse("package:$packageName")
                        }
                        startActivity(intent)
                    } catch (_: Exception) {
                        try {
                            startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                        } catch (_: Exception) {
                        }
                    }
                    result.success(true)
                }

                "openFullScreenIntentSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                        try {
                            val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                        } catch (_: Exception) {
                        }
                    }
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun getPermissionsMap(): Map<String, Boolean> {
        val notificationsGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }

        val exactAlarmsGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            am.canScheduleExactAlarms()
        } else {
            true
        }

        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        val batteryOptimizationIgnored = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            pm.isIgnoringBatteryOptimizations(packageName)
        } else {
            true
        }

        val fullScreenIntentGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.canUseFullScreenIntent()
        } else {
            true
        }

        return mapOf(
            "notificationsGranted" to notificationsGranted,
            "exactAlarmsGranted" to exactAlarmsGranted,
            "batteryOptimizationIgnored" to batteryOptimizationIgnored,
            "fullScreenIntentGranted" to fullScreenIntentGranted,
        )
    }

    override fun onDestroy() {
        methodChannel = null
        super.onDestroy()
    }
}
