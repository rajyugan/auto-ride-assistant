
package com.autoride.auto_ride_assistant

import android.app.Notification
import android.app.KeyguardManager
import android.content.Intent
import android.content.Context
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        super.configureFlutterEngine(flutterEngine)

        val prefs = getSharedPreferences(
            "ride_v2", MODE_PRIVATE
        )

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "auto_ride/native"
        ).setMethodCallHandler { call, result ->

            fun saveSettings() {
                prefs.edit()
                    .putBoolean("ola",
                        call.argument<Boolean>("ola") ?: true)
                    .putBoolean("uber",
                        call.argument<Boolean>("uber") ?: true)
                    .putBoolean("rapido",
                        call.argument<Boolean>("rapido") ?: true)
                    .putFloat("fare",
                        (call.argument<Double>("fare") ?: 50.0)
                            .toFloat())
                    .putFloat("pickup",
                        (call.argument<Double>("pickup") ?: 2.0)
                            .toFloat())
                    .putFloat("drop",
                        (call.argument<Double>("drop") ?: 15.0)
                            .toFloat())
                    .commit()
            }

            when (call.method) {

                "openSettings" -> {
                    startActivity(
                        Intent(
                            Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS
                        )
                    )
                    result.success(true)
                }

                "save" -> {
                    prefs.edit().putLong("armedAt", 0).commit()
                    saveSettings()
                    result.success(true)
                }

                "arm" -> {
                    if (!RideNotificationService.connected) {
                        result.error(
                            "NOT_CONNECTED",
                            "Enable notification access first",
                            null
                        )
                    } else if (prefs.getBoolean("locked", false)) {
                        result.error(
                            "BOOKING_LOCKED",
                            "Verify previous booking first",
                            null
                        )
                    } else {
                        saveSettings()

                        prefs.edit()
                            .putLong(
                                "armedAt",
                                System.currentTimeMillis()
                            )
                            .putString(
                                "status",
                                "Waiting for matching ride"
                            )
                            .commit()

                        result.success(true)
                    }
                }

                "stop" -> {
                    prefs.edit()
                        .putLong("armedAt", 0)
                        .putString("status", "Auto accept stopped")
                        .commit()
                    result.success(true)
                }

                "resetLock" -> {
                    prefs.edit()
                        .putBoolean("locked", false)
                        .putLong("armedAt", 0)
                        .putString(
                            "status",
                            "Booking lock released"
                        )
                        .commit()
                    result.success(true)
                }

                "getState" -> {
                    val elapsed =
                        System.currentTimeMillis() -
                        prefs.getLong("armedAt", 0)

                    result.success(
                        mapOf(
                            "connected" to
                                RideNotificationService.connected,

                            "armed" to (elapsed in 0..900000L &&
                                !prefs.getBoolean("locked", false)),

                            "locked" to
                                prefs.getBoolean("locked", false),

                            "ola" to prefs.getBoolean("ola", true),
                            "uber" to prefs.getBoolean("uber", true),
                            "rapido" to prefs.getBoolean("rapido", true),

                            "fare" to
                                prefs.getFloat("fare", 50f).toDouble(),

                            "pickup" to
                                prefs.getFloat("pickup", 2f).toDouble(),

                            "drop" to
                                prefs.getFloat("drop", 15f).toDouble(),

                            "status" to prefs.getString(
                                "status",
                                "Waiting for notifications"
                            )
                        )
                    )
                }

                else -> result.notImplemented()
            }
        }
    }
}

class RideNotificationService : NotificationListenerService() {

    companion object {
        @Volatile
        var connected = false
    }

    private val platforms = mapOf(
        "com.olacabs.oladriver" to "ola",
        "com.ubercab.driver" to "uber",
        "com.rapido.rider" to "rapido"
    )

    private val acceptTitles = setOf(
        "accept",
        "accept ride",
        "accept trip",
        "accept booking"
    )

    override fun onListenerConnected() {
        super.onListenerConnected()
        connected = true
    }

    override fun onListenerDisconnected() {
        connected = false

        getSharedPreferences("ride_v2", MODE_PRIVATE)
            .edit()
            .putLong("armedAt", 0)
            .commit()

        super.onListenerDisconnected()
    }

    override fun onNotificationPosted(
        sbn: StatusBarNotification
    ) {

        val platform = platforms[sbn.packageName] ?: return

        val prefs = getSharedPreferences(
            "ride_v2", MODE_PRIVATE
        )

        if (!prefs.getBoolean(platform, true)) return

        val extras = sbn.notification.extras

        val title = extras.getCharSequence(
            Notification.EXTRA_TITLE
        )?.toString() ?: ""

        val message = extras.getCharSequence(
            Notification.EXTRA_BIG_TEXT
        )?.toString()
            ?: extras.getCharSequence(
                Notification.EXTRA_TEXT
            )?.toString()
            ?: ""

        val text = "$title\n$message"

        val isRideRequest = Regex(
            """\b(?:ride request|trip request|booking request|new ride|new trip|new booking)\b""",
            RegexOption.IGNORE_CASE
        ).containsMatchIn(text)

        if (!isRideRequest) return

        fun status(message: String) {
            prefs.edit()
                .putString("status", "${platform.uppercase()}\n$message")
                .apply()
        }

        if (prefs.getBoolean("locked", false)) {
            return
        }

        fun extract(pattern: String): Double? {
            return Regex(pattern, RegexOption.IGNORE_CASE)
                .findAll(text)
                .mapNotNull {
                    it.groupValues[1].toDoubleOrNull()
                }
                .distinct()
                .toList()
                .singleOrNull()
        }

        val rideFare = extract(
            """\b(?:estimated\s+fare|fare)\s*[:=]?\s*(?:₹|INR|Rs\.?)\s*(\d+(?:\.\d{1,2})?)(?![\d.,])"""
        )

        val pickupDistance = extract(
            """\bpickup(?:\s+distance)?\s*[:=]?\s*(\d+(?:\.\d+)?)\s*km\b"""
        )

        val tripDistance = extract(
            """\b(?:trip|drop|ride)\s+distance\s*[:=]?\s*(\d+(?:\.\d+)?)\s*km\b"""
        )

        if (rideFare == null ||
            pickupDistance == null ||
            tripDistance == null
        ) {
            status("Ride detected: insufficient fare or distance data")
            return
        }

        val summary =
            "Fare: ₹$rideFare\n" +
            "Pickup: $pickupDistance km\n" +
            "Trip: $tripDistance km"

        val matches =
            rideFare >= prefs.getFloat("fare", 50f) &&
            pickupDistance <= prefs.getFloat("pickup", 2f) &&
            tripDistance <= prefs.getFloat("drop", 15f)

        if (!matches) {
            status("$summary\nFiltered out")
            return
        }

        val action = sbn.notification.actions
            ?.filter {
                it.title.toString().trim().lowercase() in acceptTitles
            }
            ?.singleOrNull()

        if (action == null || action.actionIntent == null) {
            status("$summary\nNo supported Accept action")
            return
        }

        val armedAt = prefs.getLong("armedAt", 0)
        val now = System.currentTimeMillis()

        if (now - armedAt !in 0..900000L ||
            sbn.postTime < armedAt ||
            now - sbn.postTime !in 0..15000L
        ) {
            status("$summary\nMatching ride detected; not armed or stale")
            return
        }

        val keyguard =
            getSystemService(Context.KEYGUARD_SERVICE)
                as KeyguardManager

        val power =
            getSystemService(Context.POWER_SERVICE)
                as PowerManager

        if (keyguard.isKeyguardLocked ||
            !power.isInteractive
        ) {
            status("$summary\nDevice locked or screen off")
            return
        }

        val pending = action.actionIntent

        if (Build.VERSION.SDK_INT < 31 ||
            pending.creatorPackage != sbn.packageName ||
            action.isAuthenticationRequired ||
            !action.remoteInputs.isNullOrEmpty() ||
            !(pending.isBroadcast ||
              pending.isService ||
              pending.isForegroundService)
        ) {
            status("$summary\nUnsupported acceptance action")
            return
        }

        val token = "${sbn.key}:${sbn.postTime}"

        if (prefs.getString("lastToken", "") == token) {
            status("$summary\nDuplicate notification ignored")
            return
        }

        val saved = prefs.edit()
            .putBoolean("locked", true)
            .putLong("armedAt", 0)
            .putString("lastToken", token)
            .putString("status", "Acceptance attempt pending verification")
            .commit()

        if (!saved) {
            status("Storage error; acceptance cancelled")
            return
        }

        try {
            pending.send()

            status(
                "$summary\n" +
                "Accept action sent. Verify booking in driver app."
            )
        } catch (e: Exception) {
            status(
                "$summary\n" +
                "Acceptance failed. Verify before releasing lock."
            )
        }
    }
}
