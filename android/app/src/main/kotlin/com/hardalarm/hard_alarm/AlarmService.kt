package com.hardalarm.hard_alarm

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat
import org.json.JSONObject

class AlarmService : Service() {
    companion object {
        const val CHANNEL_ID = "hard_alarm_ringing_channel"
        const val NOTIFICATION_ID = 7771
        const val ACTION_START_ALARM = "com.hardalarm.hard_alarm.START_ALARM_SERVICE"
        const val ACTION_STOP_ALARM = "com.hardalarm.hard_alarm.STOP_ALARM_SERVICE"

        @Volatile
        var activeAlarm: AlarmRecord? = null
            private set
    }

    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var previousAlarmVolume: Int? = null
    private val handler = Handler(Looper.getMainLooper())
    private var volumeLockRunnable: Runnable? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP_ALARM) {
            stopAlarmAndSelf()
            return START_NOT_STICKY
        }

        val rawJson = intent?.getStringExtra("alarm_json")
        val alarm = try {
            if (!rawJson.isNullOrEmpty()) {
                AlarmRecord.fromJson(JSONObject(rawJson))
            } else {
                AlarmRecord(
                    id = 999999,
                    hour = 6,
                    minute = 0,
                    label = "Wake Up!",
                    days = emptyList(),
                    enabled = true,
                    strictMode = true,
                    maxVolume = true,
                    vibrate = true,
                    holdSeconds = 10,
                )
            }
        } catch (_: Exception) {
            return START_NOT_STICKY
        }

        activeAlarm = alarm
        createNotificationChannel()
        acquireWakeLock()

        val notification = buildAlarmNotification(alarm)
        startForeground(NOTIFICATION_ID, notification)

        startAudio(alarm)
        if (alarm.vibrate) {
            startVibration()
        }

        // Notify UI immediately if already open, or launch MainActivity over lock screen
        MainActivity.notifyAlarmRinging(alarm)
        launchFullScreenActivity(alarm)

        return START_STICKY
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Hard Alarm Ringing",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Urgent full-screen alarm alerts"
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setSound(null, null)
                enableVibration(false)
            }
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildAlarmNotification(alarm: AlarmRecord): Notification {
        val fullScreenIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("ringing_alarm_json", alarm.toJson().toString())
        }
        val fullScreenPendingIntent = PendingIntent.getActivity(
            this,
            9001,
            fullScreenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("HARD ALARM • ${alarm.label}")
            .setContentText(
                if (alarm.strictMode) "Strict Mode — No Snooze! Open to hold & stop."
                else "Tap to stop alarm."
            )
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(fullScreenPendingIntent)
            .setFullScreenIntent(fullScreenPendingIntent, true)
            .build()
    }

    private fun launchFullScreenActivity(alarm: AlarmRecord) {
        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("ringing_alarm_json", alarm.toJson().toString())
        }
        try {
            startActivity(intent)
        } catch (_: Exception) {
            // Full-screen notification intent will handle it on restricted devices
        }
    }

    private fun acquireWakeLock() {
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (wakeLock?.isHeld != true) {
            wakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "HardAlarm::AlarmWakeLock",
            ).apply {
                acquire(15 * 60 * 1000L) // max 15 min safety timeout
            }
        }
    }

    private fun startAudio(alarm: AlarmRecord) {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (alarm.maxVolume) {
            if (previousAlarmVolume == null) {
                previousAlarmVolume = audioManager.getStreamVolume(AudioManager.STREAM_ALARM)
            }
            enforceMaxAlarmVolume(audioManager)
            if (alarm.strictMode) {
                volumeLockRunnable = object : Runnable {
                    override fun run() {
                        if (activeAlarm != null) {
                            enforceMaxAlarmVolume(audioManager)
                            handler.postDelayed(this, 1000L)
                        }
                    }
                }
                handler.postDelayed(volumeLockRunnable!!, 1000L)
            }
        }

        val alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)

        try {
            mediaPlayer?.stop()
            mediaPlayer?.release()
            mediaPlayer = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(this@AlarmService, alarmUri)
                isLooping = true
                prepare()
                start()
            }
        } catch (_: Exception) {
            // Ignore audio init errors gracefully
        }
    }

    private fun enforceMaxAlarmVolume(audioManager: AudioManager) {
        try {
            val max = audioManager.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            audioManager.setStreamVolume(AudioManager.STREAM_ALARM, max, 0)
        } catch (_: SecurityException) {
            // Some OEMs/DND policies may restrict changing volume
        }
    }

    private fun startVibration() {
        vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vm.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }

        val pattern = longArrayOf(0, 700, 300, 700, 300)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0))
        } else {
            @Suppress("DEPRECATION")
            vibrator?.vibrate(pattern, 0)
        }
    }

    private fun stopAlarmAndSelf() {
        volumeLockRunnable?.let { handler.removeCallbacks(it) }
        volumeLockRunnable = null

        try {
            mediaPlayer?.stop()
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null

        try {
            vibrator?.cancel()
        } catch (_: Exception) {
        }
        vibrator = null

        previousAlarmVolume?.let { prev ->
            try {
                val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                audioManager.setStreamVolume(AudioManager.STREAM_ALARM, prev, 0)
            } catch (_: Exception) {
            }
        }
        previousAlarmVolume = null

        try {
            if (wakeLock?.isHeld == true) wakeLock?.release()
        } catch (_: Exception) {
        }
        wakeLock = null

        activeAlarm = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        stopAlarmAndSelf()
        super.onDestroy()
    }
}
