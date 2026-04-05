package com.dimit.app.dim_it

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isOverlayPermissionGranted" -> {
                    result.success(Settings.canDrawOverlays(this))
                }
                "openOverlaySettings" -> {
                    val intent = Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:$packageName"),
                    )
                    startActivity(intent)
                    result.success(null)
                }
                "startDimmer" -> {
                    if (!Settings.canDrawOverlays(this)) {
                        result.error(
                            "no_permission",
                            "Overlay permission not granted",
                            null,
                        )
                        return@setMethodCallHandler
                    }
                    val intensity = (call.argument<Number>("intensity")?.toInt() ?: 30)
                        .coerceIn(0, 100)
                    DimForegroundService.start(this, intensity)
                    result.success(null)
                }
                "stopDimmer" -> {
                    if (DimForegroundService.running) {
                        DimForegroundService.stop(this)
                    } else {
                        DimForegroundService.persistStopped(this)
                    }
                    result.success(null)
                }
                "setIntensity" -> {
                    val intensity = (call.argument<Number>("intensity")?.toInt() ?: 30)
                        .coerceIn(0, 100)
                    if (DimForegroundService.running) {
                        DimForegroundService.updateIntensity(this, intensity)
                    }
                    getSharedPreferences(DimForegroundService.PREFS_NAME, MODE_PRIVATE).edit()
                        .putInt(DimForegroundService.KEY_INTENSITY, intensity)
                        .apply()
                    result.success(null)
                }
                "isDimmerRunning" -> {
                    result.success(DimForegroundService.running)
                }
                "getState" -> {
                    result.success(DimForegroundService.readState(this))
                }
                "openBatteryOptimizationSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                            data = Uri.parse("package:$packageName")
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            startActivity(intent)
                        }
                        result.success(null)
                    } catch (_: Exception) {
                        try {
                            startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("intent_failed", e.message, null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    companion object {
        private const val CHANNEL = "com.dimit.app.dim_it/dim_overlay"
    }
}
