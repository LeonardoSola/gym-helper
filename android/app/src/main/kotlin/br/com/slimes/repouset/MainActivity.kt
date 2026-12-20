package br.com.slimes.repouset

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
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
 */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private val handler = Handler(Looper.getMainLooper())
    private var pendingAlert: Runnable? = null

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
        val alert = Runnable {
            pendingAlert = null
            vibrate()
            showNotification(title, body, channelName)
        }
        pendingAlert = alert
        handler.postDelayed(alert, delayMs.coerceAtLeast(0))
    }

    private fun cancelRestAlert() {
        pendingAlert?.let { handler.removeCallbacks(it) }
        pendingAlert = null
        notificationManager().cancel(NOTIFICATION_ID)
    }

    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 0)
        }
    }

    private fun vibrate() {
        val vibrator: Vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        if (!vibrator.hasVibrator()) return
        // Alarm usage, so the system lets the vibration through while the
        // app is in the background.
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createWaveform(VIBRATION_PATTERN, -1), attributes)
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(VIBRATION_PATTERN, -1, attributes)
        }
    }

    private fun showNotification(title: String, body: String, channelName: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return // The vibration alone still tells the user.
        }
        val manager = notificationManager()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                NOTIFICATION_CHANNEL,
                channelName,
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                // The vibration is played separately, see vibrate().
                enableVibration(false)
                setSound(null, null)
            }
            manager.createNotificationChannel(channel)
        }
        val openApp = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, NOTIFICATION_CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this).setPriority(Notification.PRIORITY_HIGH)
        }
        val notification = builder
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(BRAND_ORANGE)
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(Notification.CATEGORY_ALARM)
            .setContentIntent(openApp)
            .setAutoCancel(true)
            .apply {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    setTimeoutAfter(NOTIFICATION_TIMEOUT_MS)
                }
            }
            .build()
        manager.notify(NOTIFICATION_ID, notification)
    }

    private fun notificationManager() =
        getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    private companion object {
        const val CHANNEL = "repouset/native"
        const val NOTIFICATION_CHANNEL = "rest_over"
        const val NOTIFICATION_ID = 1
        const val NOTIFICATION_TIMEOUT_MS = 10 * 60 * 1000L
        const val DEFAULT_SCROLL_FACTOR = 64f
        const val BRAND_ORANGE = 0xFFFF6B1A.toInt()
        val VIBRATION_PATTERN = longArrayOf(0, 400, 200, 400, 200, 400)
    }
}
