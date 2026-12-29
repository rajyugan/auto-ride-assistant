
package com.autoride.auto_ride_assistant

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class RideNotificationService : NotificationListenerService() {

    override fun onListenerConnected() {
        super.onListenerConnected()

        getSharedPreferences("ride_data", MODE_PRIVATE)
            .edit()
            .putBoolean("connected", true)
            .apply()
    }

    override fun onListenerDisconnected() {
        getSharedPreferences("ride_data", MODE_PRIVATE)
            .edit()
            .putBoolean("connected", false)
            .apply()

        super.onListenerDisconnected()
    }

    override fun onNotificationPosted(
        sbn: StatusBarNotification
    ) {

        val platform = when (sbn.packageName) {
            "com.olacabs.oladriver" -> "OLA"
            "com.ubercab.driver" -> "UBER"
            "com.rapido.rider" -> "RAPIDO"
            else -> return
        }

        val extras = sbn.notification.extras

        val title = extras.getCharSequence(
            Notification.EXTRA_TITLE
        )?.toString() ?: ""

        val message = extras.getCharSequence(
            Notification.EXTRA_TEXT
        )?.toString() ?: ""

        getSharedPreferences("ride_data", MODE_PRIVATE)
            .edit()
            .putString("platform", platform)
            .putString("title", title)
            .putString("message", message)
            .putLong("received_at", System.currentTimeMillis())
            .apply()
    }
}
