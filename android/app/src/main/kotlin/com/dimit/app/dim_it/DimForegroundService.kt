package com.dimit.app.dim_it

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

class DimForegroundService : Service() {

    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var lastIntensityPercent: Int = 30
    private var overlaySuppressed: Boolean = false

    private val prefs by lazy { getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE) }

    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    overlaySuppressed = true
                    setOverlayAlpha(0f)
                }
                Intent.ACTION_SCREEN_ON -> {
                    val km = getSystemService(KEYGUARD_SERVICE) as KeyguardManager
                    overlaySuppressed = km.isKeyguardLocked
                    if (overlaySuppressed) {
                        setOverlayAlpha(0f)
                    } else {
                        restoreOverlayAlphaFromIntensity()
                    }
                }
                Intent.ACTION_USER_PRESENT -> {
                    overlaySuppressed = false
                    restoreOverlayAlphaFromIntensity()
                }
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        running = true
        createNotificationChannel()
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_USER_PRESENT)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(screenReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(screenReceiver, filter)
        }
        lastIntensityPercent = prefs.getInt(KEY_INTENSITY, 30).coerceIn(0, 100)
        val km = getSystemService(KEYGUARD_SERVICE) as KeyguardManager
        overlaySuppressed = km.isKeyguardLocked
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                prefs.edit().putBoolean(KEY_ENABLED, false).apply()
                teardownOverlay()
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_START, ACTION_UPDATE -> {
                intent.getIntExtra(EXTRA_INTENSITY, -1).takeIf { it >= 0 }?.let {
                    lastIntensityPercent = it.coerceIn(0, 100)
                    prefs.edit()
                        .putInt(KEY_INTENSITY, lastIntensityPercent)
                        .putBoolean(KEY_ENABLED, true)
                        .apply()
                }
                if (!Settings.canDrawOverlays(this)) {
                    stopSelf()
                    return START_NOT_STICKY
                }
                startAsForeground()
                if (overlaySuppressed) {
                    ensureOverlayAdded()
                    setOverlayAlpha(0f)
                } else {
                    showOverlay(lastIntensityPercent)
                }
            }
            else -> {
                if (prefs.getBoolean(KEY_ENABLED, false) && Settings.canDrawOverlays(this)) {
                    lastIntensityPercent = prefs.getInt(KEY_INTENSITY, 30).coerceIn(0, 100)
                    startAsForeground()
                    val km = getSystemService(KEYGUARD_SERVICE) as KeyguardManager
                    overlaySuppressed = km.isKeyguardLocked || !isScreenOn()
                    if (overlaySuppressed) {
                        ensureOverlayAdded()
                        setOverlayAlpha(0f)
                    } else {
                        showOverlay(lastIntensityPercent)
                    }
                }
            }
        }
        return START_STICKY
    }

    private fun isScreenOn(): Boolean {
        val powerManager = getSystemService(POWER_SERVICE) as android.os.PowerManager
        return powerManager.isInteractive
    }

    override fun onDestroy() {
        running = false
        try {
            unregisterReceiver(screenReceiver)
        } catch (_: Exception) {
        }
        teardownOverlay()
        super.onDestroy()
    }

    private fun startAsForeground() {
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun createNotificationChannel() {
        val nm = getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            CHANNEL_ID,
            getString(R.string.dim_notification_channel_name),
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            setShowBadge(false)
            lockscreenVisibility = Notification.VISIBILITY_SECRET
        }
        nm.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val openApp = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(getString(R.string.dim_notification_title))
            .setContentText(getString(R.string.dim_notification_text))
            .setSmallIcon(android.R.drawable.ic_menu_day)
            .setContentIntent(openApp)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()
    }

    private fun showOverlay(intensityPercent: Int) {
        if (!Settings.canDrawOverlays(this)) return
        ensureOverlayAdded()
        val alpha = intensityPercent / 100f
        setOverlayAlpha(alpha)
    }

    private fun ensureOverlayAdded() {
        if (overlayView != null) return
        val wm = getSystemService(WINDOW_SERVICE) as WindowManager
        windowManager = wm
        val v = View(this).apply {
            setBackgroundColor(Color.BLACK)
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
        }
        overlayView = v
        val type = WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        val flags = (
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS or
                WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED
            )
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            type,
            flags,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.FILL
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }
        wm.addView(v, params)
    }

    private fun setOverlayAlpha(alpha: Float) {
        overlayView?.alpha = alpha.coerceIn(0f, 1f)
    }

    private fun restoreOverlayAlphaFromIntensity() {
        val alpha = lastIntensityPercent / 100f
        setOverlayAlpha(alpha)
    }

    private fun teardownOverlay() {
        val v = overlayView ?: return
        val wm = windowManager ?: getSystemService(WINDOW_SERVICE) as WindowManager
        try {
            wm.removeView(v)
        } catch (_: Exception) {
        }
        overlayView = null
        windowManager = null
    }

    companion object {
        const val PREFS_NAME = "dim_it_overlay"
        const val KEY_ENABLED = "enabled"
        const val KEY_INTENSITY = "intensity"

        private const val CHANNEL_ID = "dim_it_foreground"
        private const val NOTIFICATION_ID = 42
        private const val EXTRA_INTENSITY = "intensity"
        const val ACTION_START = "com.dimit.app.dim_it.START"
        const val ACTION_UPDATE = "com.dimit.app.dim_it.UPDATE"
        const val ACTION_STOP = "com.dimit.app.dim_it.STOP"

        @Volatile
        var running: Boolean = false
            private set

        fun start(context: Context, intensity: Int) {
            val i = Intent(context, DimForegroundService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_INTENSITY, intensity.coerceIn(0, 100))
            }
            ContextCompat.startForegroundService(context, i)
        }

        fun updateIntensity(context: Context, intensity: Int) {
            val i = Intent(context, DimForegroundService::class.java).apply {
                action = ACTION_UPDATE
                putExtra(EXTRA_INTENSITY, intensity.coerceIn(0, 100))
            }
            ContextCompat.startForegroundService(context, i)
        }

        fun stop(context: Context) {
            if (!running) {
                persistStopped(context)
                return
            }
            val i = Intent(context, DimForegroundService::class.java).apply { action = ACTION_STOP }
            context.startService(i)
        }

        fun readState(context: Context): Map<String, Any?> {
            val p = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return mapOf(
                "enabled" to p.getBoolean(KEY_ENABLED, false),
                "intensity" to p.getInt(KEY_INTENSITY, 30),
                "running" to running,
            )
        }

        fun persistStopped(context: Context) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
                .putBoolean(KEY_ENABLED, false)
                .apply()
        }
    }
}
