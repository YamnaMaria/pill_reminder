package com.yumcore.pill_reminder

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.yumcore.pill_reminder/android_reliability"
    private val requestCodePostNotifications = 4101
    private var pendingNotificationResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getReliabilityStatus" -> result.success(buildReliabilityStatus())
                    "requestPostNotifications" -> requestPostNotificationsPermission(result)
                    "openAppNotificationSettings" -> {
                        openAppNotificationSettings()
                        result.success(true)
                    }
                    "openChannelSettings" -> {
                        val channelId = call.argument<String>("channelId")
                        openChannelSettings(channelId)
                        result.success(true)
                    }
                    "openExactAlarmSettings" -> {
                        openExactAlarmSettings()
                        result.success(true)
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        requestIgnoreBatteryOptimizations()
                        result.success(true)
                    }
                    "consumePendingReconcile" -> {
                        val prefs = getSharedPreferences(
                            RescheduleBroadcastReceiver.PREFS_NAME,
                            Context.MODE_PRIVATE
                        )
                        val pending = prefs.getBoolean(
                            RescheduleBroadcastReceiver.KEY_PENDING_RECONCILE,
                            false
                        )
                        if (pending) {
                            prefs.edit()
                                .putBoolean(RescheduleBroadcastReceiver.KEY_PENDING_RECONCILE, false)
                                .apply()
                        }
                        result.success(pending)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun buildReliabilityStatus(): Map<String, Any> {
        val nmCompat = NotificationManagerCompat.from(this)
        val notificationsEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED && nmCompat.areNotificationsEnabled()
        } else {
            nmCompat.areNotificationsEnabled()
        }

        val alarmManager = getSystemService(Context.ALARM_SERVICE) as? AlarmManager
        val canScheduleExactAlarms = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            alarmManager?.canScheduleExactAlarms() ?: false
        } else {
            true
        }

        val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager
        val isIgnoringBattery = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            powerManager?.isIgnoringBatteryOptimizations(packageName) ?: true
        } else {
            true
        }

        val channelImportances = mutableMapOf<String, Int>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            val channels = listOf(
                "pill_critical",
                "pill_followup",
                "water_reminders",
                "health_engagement"
            )
            for (id in channels) {
                val ch = nm?.getNotificationChannel(id)
                channelImportances[id] = ch?.importance ?: -1
            }
        }

        val prefs = getSharedPreferences(PREFS_PERMISSION, Context.MODE_PRIVATE)
        val askCount = prefs.getInt(KEY_NOTIFICATION_ASK_COUNT, 0)
        val permanentlyDenied = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            !notificationsEnabled &&
                askCount >= 2 &&
                !ActivityCompat.shouldShowRequestPermissionRationale(
                    this,
                    Manifest.permission.POST_NOTIFICATIONS
                )
        } else {
            false
        }

        return mapOf(
            "notificationsEnabled" to notificationsEnabled,
            "canScheduleExactAlarms" to canScheduleExactAlarms,
            "isIgnoringBatteryOptimizations" to isIgnoringBattery,
            "askCount" to askCount,
            "permanentlyDenied" to permanentlyDenied,
            "sdkInt" to Build.VERSION.SDK_INT,
            "channelImportances" to channelImportances
        )
    }

    private fun requestPostNotificationsPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(NotificationManagerCompat.from(this).areNotificationsEnabled())
            return
        }
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) {
            result.success(true)
            return
        }

        val prefs = getSharedPreferences(PREFS_PERMISSION, Context.MODE_PRIVATE)
        val askCount = prefs.getInt(KEY_NOTIFICATION_ASK_COUNT, 0)
        if (askCount >= 2 &&
            !ActivityCompat.shouldShowRequestPermissionRationale(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            )
        ) {
            // 2-strike rule: redirect straight to Android notification settings.
            openAppNotificationSettings()
            result.success(false)
            return
        }

        prefs.edit().putInt(KEY_NOTIFICATION_ASK_COUNT, askCount + 1).apply()
        pendingNotificationResult?.success(false)
        pendingNotificationResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            requestCodePostNotifications
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == requestCodePostNotifications) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotificationResult?.success(granted)
            pendingNotificationResult = null
        }
    }

    private fun openAppNotificationSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            }
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
            }
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }

    private fun openChannelSettings(channelId: String?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !channelId.isNullOrBlank()) {
            val intent = Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                putExtra(Settings.EXTRA_CHANNEL_ID, channelId)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        } else {
            openAppNotificationSettings()
        }
    }

    private fun openExactAlarmSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                data = Uri.parse("package:$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        } else {
            openAppNotificationSettings()
        }
    }

    private fun requestIgnoreBatteryOptimizations() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                data = Uri.parse("package:$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            try {
                startActivity(intent)
            } catch (_: Exception) {
                val fallback = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(fallback)
            }
        }
    }

    companion object {
        private const val PREFS_PERMISSION = "hydrodose_permission_state"
        private const val KEY_NOTIFICATION_ASK_COUNT = "post_notifications_ask_count"
    }
}
