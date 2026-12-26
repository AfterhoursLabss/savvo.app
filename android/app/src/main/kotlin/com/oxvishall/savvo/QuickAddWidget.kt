package com.oxvishall.savvo

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.widget.RemoteViews
import java.time.LocalDate
import java.time.ZoneId
import java.util.concurrent.Executors
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sqrt

/**
 * Home screen widget: this month as a skyline with what was spent, and
 * buttons that open Savvo straight into Quick add with a category picked, so
 * only the amount is left to type (see [LaunchBridge] for the Dart side).
 * Narrow, it shows today and the last seven days with one button.
 *
 * The figures come from [WidgetSnapshot]; [SavvoApplication] calls [refresh]
 * when they change, also while Savvo is closed. The eye hides the amount.
 */
class QuickAddWidget : AppWidgetProvider() {

    companion object {
        /** Intent extra: the category id to open Quick add with ("" = none). */
        const val EXTRA_QUICK_ADD = "com.oxvishall.savvo.QUICK_ADD"

        private const val ACTION_EYE = "com.oxvishall.savvo.WIDGET_EYE"
        private const val ACTION_MIDNIGHT = "com.oxvishall.savvo.WIDGET_MIDNIGHT"
        private const val PREFS = "savvo_widget"
        private const val HIDDEN = "amount_hidden"

        /** Request codes of the PendingIntents after the buttons'. */
        private const val OPEN = 10
        private const val EYE = 11
        private const val MIDNIGHT = 12

        /** The shortest wait Android grants an inexact alarm; `set` can take an hour. */
        private const val WINDOW_MS = 10 * 60_000L

        /** Half of the eye's 48 dp tap area. */
        private const val EYE_REACH = 24f

        private val BUTTONS = listOf(
            R.id.widget_food to "food",
            R.id.widget_travel to "travel",
            R.id.widget_groceries to "groceries",
            R.id.widget_other to "",
        )

        /** One at a time, off the main thread: painting takes a moment. */
        private val painter = Executors.newSingleThreadExecutor()

        private fun widget(context: Context) = ComponentName(context, QuickAddWidget::class.java)

        /** Ids of the widgets on the home screen. */
        fun ids(context: Context): IntArray =
            AppWidgetManager.getInstance(context)?.getAppWidgetIds(widget(context)) ?: IntArray(0)

        /** Paints every widget again, then calls [done]. */
        fun refresh(context: Context, done: () -> Unit = {}) {
            val app = context.applicationContext
            painter.execute {
                try {
                    val ids = ids(app)
                    if (ids.isNotEmpty()) paint(app, ids)
                } finally {
                    done()
                }
            }
        }

        private fun paint(context: Context, ids: IntArray) {
            val manager = AppWidgetManager.getInstance(context)
            val view = WidgetSnapshot.read(context, LocalDate.now())
            val hidden = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getBoolean(HIDDEN, false)
            val art = WidgetArt(context)
            for (id in ids) {
                manager.updateAppWidget(id, views(context, art, manager.getAppWidgetOptions(id), view, hidden))
            }
            scheduleMidnight(context)
        }

        /** The widget at every size this launcher may show it in. */
        private fun views(
            context: Context,
            art: WidgetArt,
            options: Bundle,
            view: WidgetView?,
            hidden: Boolean,
        ): RemoteViews {
            fun spec(width: Float, height: Float) = WidgetArt.Spec(view, width, height, hidden)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                @Suppress("DEPRECATION")
                val sizes = options.getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
                    ?.filter { it.width > 0 && it.height > 0 }?.distinct()?.take(4)
                if (!sizes.isNullOrEmpty()) {
                    val scale = scale(context, sizes.sumOf { (it.width * it.height).toDouble() })
                    return RemoteViews(
                        sizes.associateWith { views(context, art, spec(it.width, it.height), scale) },
                    )
                }
            }
            fun dp(key: String, fallback: Float) = options.getInt(key).takeIf { it > 0 }?.toFloat() ?: fallback
            val narrow = dp(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 340f)
            val tall = dp(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 180f)
            val broad = dp(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, narrow)
            val low = dp(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, tall)
            val scale = scale(context, (narrow * tall + broad * low).toDouble())
            val portrait = views(context, art, spec(narrow, tall), scale)
            if (broad == narrow && low == tall) return portrait
            return RemoteViews(views(context, art, spec(broad, low), scale), portrait)
        }

        /**
         * Pixels to a dp. Android refuses widgets whose pictures take more
         * than one and a half screens, so very large ones are painted a
         * little coarser. [area] is in dp², once per size.
         */
        private fun scale(context: Context, area: Double): Float {
            val screen = context.resources.displayMetrics
            val allowed = 1.2 * screen.widthPixels * screen.heightPixels
            // By day and by night.
            val wanted = 2 * area * screen.density * screen.density
            return screen.density * min(1.0, sqrt(allowed / wanted)).toFloat()
        }

        private fun views(context: Context, art: WidgetArt, spec: WidgetArt.Spec, scale: Float): RemoteViews {
            val layout = if (spec.small) R.layout.widget_today else R.layout.widget_month
            val views = RemoteViews(context.packageName, layout)
            val day = art.paint(spec, WidgetArt.Palette.DAY, scale)
            views.setImageViewBitmap(R.id.widget_day, day.bitmap)
            views.setImageViewBitmap(R.id.widget_night, art.paint(spec, WidgetArt.Palette.NIGHT, scale).bitmap)

            views.setContentDescription(R.id.widget_open, describe(context, spec))
            views.setOnClickPendingIntent(R.id.widget_open, activity(context, OPEN, null))
            BUTTONS.forEachIndexed { i, (viewId, category) ->
                if (!spec.small || viewId == R.id.widget_other) {
                    views.setOnClickPendingIntent(viewId, activity(context, i, category))
                }
            }
            placeEye(context, views, day, spec.hidden)
            return views
        }

        private fun placeEye(context: Context, views: RemoteViews, art: WidgetArt.Painted, hidden: Boolean) {
            val x = art.eyeX
            val y = art.eyeY
            if (x == null || y == null) {
                views.setViewVisibility(R.id.widget_eye, android.view.View.GONE)
                return
            }
            val density = context.resources.displayMetrics.density
            fun px(dp: Float) = (dp.coerceAtLeast(0f) * density).roundToInt()
            views.setViewVisibility(R.id.widget_eye, android.view.View.VISIBLE)
            views.setViewPadding(R.id.widget_eye_place, px(x - EYE_REACH), px(y - EYE_REACH), 0, 0)
            views.setContentDescription(
                R.id.widget_eye,
                context.getString(if (hidden) R.string.widget_show else R.string.widget_hide),
            )
            views.setOnClickPendingIntent(R.id.widget_eye, broadcast(context, EYE, ACTION_EYE))
        }

        /** What TalkBack reads for the picture. */
        private fun describe(context: Context, spec: WidgetArt.Spec): String {
            val open = context.getString(R.string.widget_open)
            val view = spec.view ?: return open
            val title = if (spec.small) context.getString(R.string.widget_today) else view.title
            val amount = when {
                spec.hidden -> context.getString(R.string.widget_amount_hidden)
                spec.small -> view.week.last().amount
                else -> view.total
            }
            return "$title: $amount. $open"
        }

        /** Opens Savvo, in Quick add when there's a [category]. */
        private fun activity(context: Context, code: Int, category: String?): PendingIntent {
            // No data URI: Flutter would read it as a route to open. The
            // request code keeps the PendingIntents apart.
            val intent = Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            if (category != null) intent.putExtra(EXTRA_QUICK_ADD, category)
            return PendingIntent.getActivity(
                context,
                code,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        private fun broadcast(context: Context, code: Int, action: String): PendingIntent =
            PendingIntent.getBroadcast(
                context,
                code,
                Intent(action).setComponent(widget(context)),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

        /**
         * A new day or month: painted again within minutes of midnight.
         * Inexact and never waking the phone, so it needs no permission; a
         * sleeping phone does it when it next wakes.
         */
        private fun scheduleMidnight(context: Context) {
            val next = LocalDate.now().plusDays(1).atStartOfDay(ZoneId.systemDefault()).plusSeconds(2)
            context.getSystemService(AlarmManager::class.java)?.setWindow(
                AlarmManager.RTC,
                next.toInstant().toEpochMilli(),
                WINDOW_MS,
                broadcast(context, MIDNIGHT, ACTION_MIDNIGHT),
            )
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_EYE -> {
                val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                prefs.edit().putBoolean(HIDDEN, !prefs.getBoolean(HIDDEN, false)).apply()
                refreshNow(context)
            }
            ACTION_MIDNIGHT, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> refreshNow(context)
            else -> super.onReceive(context, intent)
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = refreshNow(context)

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) =
        refreshNow(context)

    override fun onDisabled(context: Context) {
        context.getSystemService(AlarmManager::class.java)?.cancel(broadcast(context, MIDNIGHT, ACTION_MIDNIGHT))
    }

    /** Keeps the process alive until the widgets are painted. */
    private fun refreshNow(context: Context) {
        val pending = goAsync()
        refresh(context) { pending?.finish() }
    }
}
