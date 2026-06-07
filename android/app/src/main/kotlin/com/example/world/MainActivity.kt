package com.example.world

import android.content.*
import android.hardware.*
import android.os.*
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Main Flutter host activity.
 *
 * Exposes a MethodChannel ("fitness_step_channel") so Flutter can:
 *   - startBackgroundService → launches StepCounterService as a foreground service
 *   - getSteps              → returns {steps: Int, calories: Double} from the service
 */
class MainActivity : FlutterActivity() {

    private val CHANNEL = "fitness_step_channel"

    private var serviceConnection: ServiceConnection? = null
    private var stepService: StepCounterService? = null

    private val prefs by lazy {
        getSharedPreferences(StepCounterService.PREFS_NAME, Context.MODE_PRIVATE)
    }

    // ── Flutter engine setup ───────────────────────────────────────

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startBackgroundService" -> {
                        startAndBindService()
                        result.success(null)
                    }
                    "getSteps" -> {
                        result.success(readStepData())
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // ── Service binding ────────────────────────────────────────────

    private fun startAndBindService() {
        val intent = Intent(this, StepCounterService::class.java)

        // Start as foreground service (required on Android 8+)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }

        // Bind so we can call getTodaySteps() directly
        val conn = object : ServiceConnection {
            override fun onServiceConnected(name: ComponentName?, binder: IBinder?) {
                stepService = (binder as? StepCounterService.LocalBinder)?.getService()
            }
            override fun onServiceDisconnected(name: ComponentName?) {
                stepService = null
            }
        }
        bindService(intent, conn, Context.BIND_AUTO_CREATE)
        serviceConnection = conn
    }

    private fun readStepData(): Map<String, Any> {
        val service = stepService
        val steps = service?.getTodaySteps()
            ?: prefs.getInt(StepCounterService.KEY_TODAY, 0)
        val calories = service?.getTodayCalories()
            ?: (steps * 0.04)
        return mapOf("steps" to steps, "calories" to calories)
    }

    // ── Lifecycle ──────────────────────────────────────────────────

    override fun onDestroy() {
        serviceConnection?.let { conn ->
            try { unbindService(conn) } catch (_: Exception) {}
        }
        super.onDestroy()
    }
}
