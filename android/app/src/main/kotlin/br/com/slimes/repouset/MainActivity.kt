package br.com.slimes.repouset

import android.Manifest
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import android.view.ViewConfiguration
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Hosts the Flutter UI and adds the two things Flutter does not do on its
 * own on Wear OS:
 *
 * - Rotary input (crown or bezel), forwarded to Dart as scroll deltas.
 * - The "rest is over" alert while the app is in the background: a
 *   vibration plus a notification that brings the app back. Dart schedules
 *   it when the app leaves the screen during a rest and cancels it when the
 *   app returns.
 *
 * Scheduling uses [AlarmManager] (`setExactAndAllowWhileIdle` when exact
 * alarms are allowed, otherwise `setAndAllowWhileIdle`) so the alert still
 * fires under Doze — unlike [android.os.Handler.postDelayed], which pauses.
 */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleRestAlert" -> {
                        val delayMs = (call.argument<Number>("delayMs") ?: 0).toLong()
                        val title = call.argument<String>("title") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        val channelName = call.argument<String>("channelName") ?: title
                        scheduleRestAlert(delayMs, title, body, channelName)
                        result.success(null)
                    }
                    "cancelRestAlert" -> {
                        cancelRestAlert()
                        result.success(null)
                    }
                    "requestNotificationPermission" -> {
                        requestNotificationPermission()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun dispatchGenericMotionEvent(event: MotionEvent): Boolean {
        if (event.action == MotionEvent.ACTION_SCROLL &&
            event.isFromSource(InputDevice.SOURCE_ROTARY_ENCODER)
        ) {
            val factor = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                ViewConfiguration.get(this).scaledVerticalScrollFactor
            } else {
                DEFAULT_SCROLL_FACTOR
            }
            // Clockwise is a negative AXIS_SCROLL; send it as a positive delta.
            val delta = -event.getAxisValue(MotionEvent.AXIS_SCROLL) * factor
            channel?.invokeMethod("rotary", delta.toDouble())
            return true
        }
        return super.dispatchGenericMotionEvent(event)
    }

    override fun onDestroy() {
        // The Dart side that would cancel the alert is going away with us.
        cancelRestAlert()
        channel?.setMethodCallHandler(null)
        super.onDestroy()
    }

    private fun scheduleRestAlert(delayMs: Long, title: String, body: String, channelName: String) {
        cancelRestAlert()
        val safeDelay = delayMs.coerceAtLeast(0)
        // Fire immediately when there is nothing left to wait for — no alarm needed.
        if (safeDelay == 0L) {
            RestAlertNotifier.fire(this, title, body, channelName)
            return
        }
        val triggerAt = SystemClock.elapsedRealtime() + safeDelay
        val pending = restAlertPendingIntent(title, body, channelName)
        val alarms = alarmManager()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            if (canUseExactAlarms(alarms)) {
                alarms.setExactAndAllowWhileIdle(
                    AlarmManager.ELAPSED_REALTIME_WAKEUP,
                    triggerAt,
                    pending,
                )
            } else {
                // Inexact but still Doze-aware when exact permission is missing.
                alarms.setAndAllowWhileIdle(
                    AlarmManager.ELAPSED_REALTIME_WAKEUP,
                    triggerAt,
                    pending,
                )
            }
        } else {
            @Suppress("DEPRECATION")
            alarms.setExact(AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pending)
        }
    }

    private fun cancelRestAlert() {
        // Match by action + component only (extras are ignored for equality).
        // FLAG_NO_CREATE avoids wiping extras on a PendingIntent that might
        // still be mid-delivery while we cancel.
        val existing = PendingIntent.getBroadcast(
            this,
            RestAlertReceiver.REQUEST_CODE,
            Intent(this, RestAlertReceiver::class.java).apply {
                action = RestAlertReceiver.ACTION_REST_ALERT
            },
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE,
        )
        if (existing != null) {
            alarmManager().cancel(existing)
            existing.cancel()
        }
        RestAlertNotifier.cancelNotification(this)
    }

    /**
     * Exact alarms on API 31+ require [AlarmManager.canScheduleExactAlarms].
     * We declare [android.Manifest.permission.SCHEDULE_EXACT_ALARM] (not the
     * Play-restricted [android.Manifest.permission.USE_EXACT_ALARM]) and fall
     * back gracefully when the user has revoked it.
     */
    private fun canUseExactAlarms(alarms: AlarmManager): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            alarms.canScheduleExactAlarms()
        } else {
            true
        }
    }

    private fun restAlertPendingIntent(
        title: String,
        body: String,
        channelName: String,
    ): PendingIntent {
        val intent = Intent(this, RestAlertReceiver::class.java).apply {
            action = RestAlertReceiver.ACTION_REST_ALERT
            putExtra(RestAlertNotifier.EXTRA_TITLE, title)
            putExtra(RestAlertNotifier.EXTRA_BODY, body)
            putExtra(RestAlertNotifier.EXTRA_CHANNEL_NAME, channelName)
        }
        return PendingIntent.getBroadcast(
            this,
            RestAlertReceiver.REQUEST_CODE,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    private fun alarmManager() = getSystemService(Context.ALARM_SERVICE) as AlarmManager

    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 0)
        }
    }

    private companion object {
        const val CHANNEL = "repouset/native"
        const val DEFAULT_SCROLL_FACTOR = 64f
    }
}
