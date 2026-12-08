package com.hilalsafi.cryptoclicker.services

import android.annotation.SuppressLint
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.hilalsafi.cryptoclicker.MainActivity
import com.hilalsafi.cryptoclicker.R
import com.hilalsafi.cryptoclicker.core.Reminder
import org.json.JSONArray
import org.json.JSONObject

/**
 * The reminders the player can turn on in Settings (iOS: Notifier): when Offline Mining runs out,
 * and when a daily reward is waiting. They're scheduled as the game goes to the background and
 * cleared when it comes back, so they only ever arrive while the game is closed. Each is an
 * inexact alarm that posts its notification: a few minutes late is fine, and it needs no
 * permission to schedule exact alarms. Alarms don't outlast a restart, so the scheduled ones are
 * kept and set again after one.
 */
object Reminders {
    const val CHANNEL = "reminders"
    private val ids = listOf("miners-stopped", "daily-reward")
    private const val ACTION = "com.hilalsafi.cryptoclicker.REMINDER"

    /** Whether the app may post notifications (on Android 13 and later, once the player has allowed it). */
    fun areAllowed(context: Context): Boolean = NotificationManagerCompat.from(context).areNotificationsEnabled()

    /** The channel the reminders arrive on, which the player can adjust in the system's settings. */
    fun createChannel(context: Context) {
        val channel = NotificationChannel(CHANNEL, "Reminders", NotificationManager.IMPORTANCE_DEFAULT).apply {
            description = "When your miners stop, and when a daily reward is waiting."
        }
        context.getSystemService(NotificationManager::class.java)?.createNotificationChannel(channel)
    }

    /** Replaces any scheduled reminders with these (iOS: Notifier.replace). Ones under a minute away are left out. */
    fun replace(context: Context, reminders: List<Reminder>) {
        cancelAlarms(context)
        val soonest = System.currentTimeMillis() + 60_000
        val upcoming = reminders.filter { it.id in ids && it.at * 1000 >= soonest }
        store(context).edit().putString(KEY, encode(upcoming)).apply()
        upcoming.forEach { set(context, it) }
    }

    /** Clears scheduled and delivered reminders: the player is back (iOS: Notifier.clear). */
    fun clear(context: Context) {
        cancelAlarms(context)
        store(context).edit().remove(KEY).apply()
        val notifications = NotificationManagerCompat.from(context)
        ids.forEach { notifications.cancel(notificationID(it)) }
    }

    /** Sets the kept alarms again, after a restart or an update. */
    fun restore(context: Context) {
        val now = System.currentTimeMillis()
        decode(store(context).getString(KEY, null)).filter { it.at * 1000 > now }.forEach { set(context, it) }
    }

    /** Posts a reminder whose time has come. */
    @SuppressLint("MissingPermission")
    fun post(context: Context, id: String, title: String, body: String) {
        if (!areAllowed(context)) return
        val open = PendingIntent.getActivity(
            context, 0,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        try {
            NotificationManagerCompat.from(context).notify(notificationID(id), notification)
        } catch (_: SecurityException) {
            // Notifications were turned off after the reminder was scheduled.
        }
        // Sent: it needn't be set again after a restart.
        val left = decode(store(context).getString(KEY, null)).filter { it.id != id }
        store(context).edit().putString(KEY, encode(left)).apply()
    }

    private fun set(context: Context, reminder: Reminder) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, (reminder.at * 1000).toLong(), alarm(context, reminder.id, reminder))
    }

    private fun cancelAlarms(context: Context) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        ids.forEach { alarms.cancel(alarm(context, it, null)) }
    }

    /** The alarm for a reminder: one per kind, so a new one replaces the old. */
    private fun alarm(context: Context, id: String, reminder: Reminder?): PendingIntent {
        val intent = Intent(context, ReminderReceiver::class.java).setAction("$ACTION.$id")
        if (reminder != null) {
            intent.putExtra("id", reminder.id).putExtra("title", reminder.title).putExtra("body", reminder.body)
        }
        return PendingIntent.getBroadcast(context, notificationID(id), intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun notificationID(id: String): Int = 1_000 + ids.indexOf(id).coerceAtLeast(0)

    private const val KEY = "scheduled"
    private fun store(context: Context) = context.getSharedPreferences("reminders", Context.MODE_PRIVATE)

    private fun encode(reminders: List<Reminder>): String = JSONArray().apply {
        reminders.forEach { put(JSONObject().put("id", it.id).put("at", it.at).put("title", it.title).put("body", it.body)) }
    }.toString()

    private fun decode(text: String?): List<Reminder> {
        if (text.isNullOrEmpty()) return emptyList()
        return runCatching {
            val array = JSONArray(text)
            (0 until array.length()).map { index ->
                val o = array.getJSONObject(index)
                Reminder(id = o.getString("id"), at = o.getDouble("at"), title = o.getString("title"), body = o.getString("body"))
            }
        }.getOrDefault(emptyList())
    }
}

/** Posts a reminder when its alarm goes off, and sets the alarms again after a restart or an update. */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> {
                Reminders.restore(context)
                BalanceWidget.refreshAll(context)
            }
            else -> {
                val id = intent.getStringExtra("id") ?: return
                Reminders.post(context, id, intent.getStringExtra("title").orEmpty(), intent.getStringExtra("body").orEmpty())
            }
        }
    }
}
