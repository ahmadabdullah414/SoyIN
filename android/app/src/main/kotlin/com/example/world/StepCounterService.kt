package com.example.world

import android.app.*
import android.content.*
import android.hardware.*
import android.os.*
import androidx.core.app.NotificationCompat
import java.util.Calendar

/**
 * Foreground service that tracks steps using Android's TYPE_STEP_COUNTER sensor.
 *
 * TYPE_STEP_COUNTER accumulates since the last device reboot. We store a baseline
 * at the start of each day (and on first run / reboot) so we can report today's steps.
 */
class StepCounterService : Service(), SensorEventListener {

    companion object {
        const val CHANNEL_ID = "step_counter_channel"
        const val NOTIF_ID = 101
        const val PREFS_NAME = "step_prefs"
        const val KEY_INITIAL = "initial_steps"
        const val KEY_TODAY = "today_steps"
        const val KEY_DATE = "step_date"
    }

    inner class LocalBinder : Binder() {
        fun getService(): StepCounterService = this@StepCounterService
    }

    private val binder = LocalBinder()
    private lateinit var sensorManager: SensorManager
    private var stepSensor: Sensor? = null

    private val prefs by lazy { getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE) }

    // Sensor baseline: the raw cumulative count when we started tracking today.
    // -1 means "not yet initialized".
    private var initialStepCount: Long = -1L
    private var todaySteps: Int = 0

    // ── Lifecycle ──────────────────────────────────────────────────

    override fun onCreate() {
        super.onCreate()
        sensorManager = getSystemService(SENSOR_SERVICE) as SensorManager
        stepSensor = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        loadSavedState()
        startForegroundWithNotification()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        registerSensor()
        // START_STICKY so Android restarts the service if it's killed
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder = binder

    override fun onDestroy() {
        sensorManager.unregisterListener(this)
        super.onDestroy()
    }

    // ── Sensor callbacks ───────────────────────────────────────────

    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type != Sensor.TYPE_STEP_COUNTER) return

        val rawTotal = event.values[0].toLong()

        // Check for new day
        val today = todayDateKey()
        val savedDate = prefs.getString(KEY_DATE, "")
        if (savedDate != today) {
            // New day → reset baseline to current sensor value
            initialStepCount = rawTotal
            todaySteps = 0
            saveState(today)
            updateNotification(0)
            return
        }

        // Handle device reboot or sensor counter reset:
        // After reboot the sensor restarts from 0, so rawTotal < baseline.
        if (initialStepCount < 0L || rawTotal < initialStepCount) {
            initialStepCount = rawTotal
            prefs.edit().putLong(KEY_INITIAL, initialStepCount).apply()
        }

        todaySteps = (rawTotal - initialStepCount).coerceAtLeast(0L).toInt()
        prefs.edit().putInt(KEY_TODAY, todaySteps).apply()
        updateNotification(todaySteps)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) { /* no-op */ }

    // ── Public API (called from MainActivity via bound service) ────

    fun getTodaySteps(): Int = todaySteps

    fun getTodayCalories(): Double = todaySteps * 0.04   // ~0.04 kcal per step

    // ── Helpers ────────────────────────────────────────────────────

    private fun registerSensor() {
        stepSensor?.let { sensor ->
            sensorManager.registerListener(
                this,
                sensor,
                SensorManager.SENSOR_DELAY_FASTEST   // fastest to minimise latency
            )
        }
    }

    private fun loadSavedState() {
        val today = todayDateKey()
        val savedDate = prefs.getString(KEY_DATE, "")
        if (savedDate == today) {
            initialStepCount = prefs.getLong(KEY_INITIAL, -1L)
            todaySteps = prefs.getInt(KEY_TODAY, 0)
        } else {
            // Different day — will be set properly on first sensor event
            initialStepCount = -1L
            todaySteps = 0
        }
    }

    private fun saveState(date: String) {
        prefs.edit()
            .putString(KEY_DATE, date)
            .putLong(KEY_INITIAL, initialStepCount)
            .putInt(KEY_TODAY, todaySteps)
            .apply()
    }

    private fun todayDateKey(): String {
        val c = Calendar.getInstance()
        return "${c.get(Calendar.YEAR)}-${c.get(Calendar.MONTH) + 1}-${c.get(Calendar.DAY_OF_MONTH)}"
    }

    // ── Foreground notification ────────────────────────────────────

    private fun startForegroundWithNotification() {
        createNotificationChannel()
        startForeground(NOTIF_ID, buildNotification(todaySteps))
    }

    private fun updateNotification(steps: Int) {
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(NOTIF_ID, buildNotification(steps))
    }

    private fun buildNotification(steps: Int): Notification {
        val intent = packageManager.getLaunchIntentForPackage(packageName)
        val pi = PendingIntent.getActivity(
            this, 0, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Step Tracker Active")
            .setContentText("Today: $steps steps")
            .setSmallIcon(android.R.drawable.ic_menu_directions)
            .setContentIntent(pi)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Step Counter",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows live step count in the background"
            }
            getSystemService(NotificationManager::class.java)
                ?.createNotificationChannel(channel)
        }
    }
}
