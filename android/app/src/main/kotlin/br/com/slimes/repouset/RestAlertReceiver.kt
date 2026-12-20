package br.com.slimes.repouset

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Fires the rest-completion vibration and notification when an
 * [android.app.AlarmManager] alarm delivered via [PendingIntent] wakes the
 * process — including while the screen is off or Doze is active.
 */
class RestAlertReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_REST_ALERT) return
        val title = intent.getStringExtra(RestAlertNotifier.EXTRA_TITLE).orEmpty()
        val body = intent.getStringExtra(RestAlertNotifier.EXTRA_BODY).orEmpty()
        val channelName = intent.getStringExtra(RestAlertNotifier.EXTRA_CHANNEL_NAME)
            ?: title
        RestAlertNotifier.fire(context.applicationContext, title, body, channelName)
    }

    companion object {
        const val ACTION_REST_ALERT = "br.com.slimes.repouset.action.REST_ALERT"
        const val REQUEST_CODE = 1001
    }
}
