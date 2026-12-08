package com.hilalsafi.cryptoclicker.services

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.ColorMatrixColorFilter
import android.graphics.Paint
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import com.hilalsafi.cryptoclicker.MainActivity
import com.hilalsafi.cryptoclicker.R
import com.hilalsafi.cryptoclicker.core.Widget
import com.hilalsafi.cryptoclicker.ui.design.finishMatrix
import org.json.JSONArray
import org.json.JSONObject

/**
 * The Balance widget on the home screen (iOS: BalanceWidget): the coin in the player's finish, the
 * balance as the miners earn it while the game is closed, what they make a second, how long they
 * keep going and a bar that fills as they do. The game shares its balance as it goes to the
 * background ([share]), with the moments to show until the miners stop, about every five
 * minutes; the widget moves to each in turn, as iOS's timeline does.
 */
class BalanceWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        update(context, manager, ids)
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        update(context, manager, intArrayOf(id))
    }

    override fun onDisabled(context: Context) {
        context.getSystemService(AlarmManager::class.java)?.cancel(nextMoment(context))
    }

    /** What the game shared: the coin's finish, the miners' time away, and the moments to show. */
    private class Shared(val finish: String, val anchor: Double, val end: Double, val whenTheyStop: String, val moments: List<WidgetMoment>)

    private class WidgetMoment(val at: Double, val balance: String, val rate: String, val isMining: Boolean, val label: String)

    companion object {
        private const val STORE = "widget"
        private const val KEY = "shared"

        /** Keeps the balance the game shares as it goes to the background, and shows it on every Balance widget. */
        fun share(context: Context, widget: Widget) {
            val moments = JSONArray()
            widget.moments.forEach {
                moments.put(JSONObject().put("at", it.at).put("balance", it.balance).put("rate", it.rate).put("mining", it.isMining).put("label", it.accessibility))
            }
            val shared = JSONObject()
                .put("finish", widget.finish)
                .put("anchor", widget.anchor)
                .put("end", widget.miningEndsAt)
                .put("whenTheyStop", widget.balanceWhenMiningEnds)
                .put("moments", moments)
            context.getSharedPreferences(STORE, Context.MODE_PRIVATE).edit().putString(KEY, shared.toString()).apply()
            refreshAll(context)
        }

        /** Draws every Balance widget again (after [share], a restart, or the next moment). */
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, BalanceWidget::class.java))
            if (ids.isNotEmpty()) update(context, manager, ids)
        }

        /** Whether the home screen can add the widget from the app (Android 8 and later, on most launchers). */
        fun canPin(context: Context): Boolean = AppWidgetManager.getInstance(context).isRequestPinAppWidgetSupported

        /** Asks the home screen to add the widget; it shows its own confirmation. */
        fun requestPin(context: Context) {
            AppWidgetManager.getInstance(context).requestPinAppWidget(ComponentName(context, BalanceWidget::class.java), null, null)
        }

        private fun load(context: Context): Shared? {
            val text = context.getSharedPreferences(STORE, Context.MODE_PRIVATE).getString(KEY, null) ?: return null
            return runCatching {
                val o = JSONObject(text)
                val array = o.getJSONArray("moments")
                val moments = (0 until array.length()).map { index ->
                    val m = array.getJSONObject(index)
                    WidgetMoment(m.getDouble("at"), m.getString("balance"), m.getString("rate"), m.getBoolean("mining"), m.getString("label"))
                }
                Shared(o.getString("finish"), o.getDouble("anchor"), o.getDouble("end"), o.getString("whenTheyStop"), moments)
            }.getOrNull()
        }

        private fun update(context: Context, manager: AppWidgetManager, ids: IntArray) {
            val shared = load(context)
            val now = System.currentTimeMillis() / 1000.0
            // The latest moment that has come, or the first if none has yet.
            val moment = shared?.moments?.lastOrNull { it.at <= now } ?: shared?.moments?.firstOrNull()
            val coin = shared?.let { coinImage(context, it.finish) }
            for (id in ids) {
                val views = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    // Android 12 and later pick the layout that fits as the widget is resized.
                    RemoteViews(mapOf(
                        SizeF(100f, 100f) to views(context, R.layout.widget_balance_small, shared, moment, coin, now),
                        SizeF(230f, 100f) to views(context, R.layout.widget_balance_medium, shared, moment, coin, now),
                    ))
                } else {
                    val width = manager.getAppWidgetOptions(id).getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH)
                    views(context, if (width >= 230) R.layout.widget_balance_medium else R.layout.widget_balance_small, shared, moment, coin, now)
                }
                manager.updateAppWidget(id, views)
            }
            scheduleNext(context, shared, now)
        }

        private fun views(context: Context, layout: Int, shared: Shared?, moment: WidgetMoment?, coin: Bitmap?, now: Double): RemoteViews {
            val views = RemoteViews(context.packageName, layout)
            val open = PendingIntent.getActivity(
                context, 0, Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, open)
            if (shared == null || moment == null) {
                // Before the game has shared a balance.
                views.setTextViewText(R.id.widget_balance, "—")
                views.setTextViewText(R.id.widget_rate, "Open the game to see your balance here")
                views.setViewVisibility(R.id.widget_time, View.GONE)
                views.setViewVisibility(R.id.widget_resting, View.GONE)
                views.setViewVisibility(R.id.widget_progress, View.GONE)
                views.setViewVisibility(R.id.widget_detail, View.GONE)
                views.setContentDescription(R.id.widget_root, "Crypto Clicker. Open the game to see your balance here.")
                return views
            }
            val mining = moment.isMining && now < shared.end
            if (coin != null) views.setImageViewBitmap(R.id.widget_coin, coin)
            views.setTextViewText(R.id.widget_balance, moment.balance)
            views.setTextViewText(R.id.widget_rate, if (mining) moment.rate else "Miners resting")
            views.setTextColor(R.id.widget_rate, if (mining) ORANGE else SUBTEXT)
            views.setViewVisibility(R.id.widget_time, if (mining) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.widget_resting, if (mining) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.widget_progress, if (mining) View.VISIBLE else View.GONE)
            if (mining) {
                // The time left counts down on its own between moments.
                val left = ((shared.end - now) * 1000).toLong().coerceAtLeast(0)
                views.setChronometer(R.id.widget_countdown, SystemClock.elapsedRealtime() + left, null, true)
                views.setChronometerCountDown(R.id.widget_countdown, true)
                val span = (shared.end - shared.anchor).coerceAtLeast(1.0)
                views.setProgressBar(R.id.widget_progress, 1_000, (((now - shared.anchor) / span) * 1_000).toInt().coerceIn(0, 1_000), false)
            }
            // The wider widget says what the miners will have made, or how to wake them.
            views.setTextViewText(R.id.widget_detail, if (mining) "${shared.whenTheyStop} when the miners stop" else "Open the game to collect and keep mining")
            views.setViewVisibility(R.id.widget_detail, if (layout == R.layout.widget_balance_medium) View.VISIBLE else View.GONE)
            views.setContentDescription(R.id.widget_root, moment.label)
            return views
        }

        /** An update at the next moment, until the miners stop: inexact, and only once the phone is awake. */
        private fun scheduleNext(context: Context, shared: Shared?, now: Double) {
            val alarms = context.getSystemService(AlarmManager::class.java) ?: return
            val next = shared?.moments?.firstOrNull { it.at > now + 1 }
            if (next == null) {
                alarms.cancel(nextMoment(context))
            } else {
                alarms.set(AlarmManager.RTC, (next.at * 1000).toLong(), nextMoment(context))
            }
        }

        private fun nextMoment(context: Context): PendingIntent {
            val manager = AppWidgetManager.getInstance(context)
            val intent = Intent(context, BalanceWidget::class.java)
                .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, manager.getAppWidgetIds(ComponentName(context, BalanceWidget::class.java)))
            return PendingIntent.getBroadcast(context, 7, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        }

        /** The gold coin recoloured to the finish, as the game draws it. */
        private fun coinImage(context: Context, finish: String): Bitmap? {
            val options = BitmapFactory.Options().apply { inPreferredConfig = Bitmap.Config.ARGB_8888 }
            val source = BitmapFactory.decodeResource(context.resources, R.drawable.coin_small, options) ?: return null
            val size = 240
            val scaled = Bitmap.createScaledBitmap(source, size, size, true)
            val matrix = finishMatrix(finish) ?: return scaled
            val result = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            Canvas(result).drawBitmap(scaled, 0f, 0f, Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG).apply {
                colorFilter = ColorMatrixColorFilter(matrix)
            })
            return result
        }

        private const val ORANGE = 0xFFF7941A.toInt()
        private const val SUBTEXT = 0xB3FFFFFF.toInt()
    }
}
