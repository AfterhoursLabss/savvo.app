package com.oxvishall.savvo

import android.content.Context
import java.time.LocalDate
import java.time.temporal.ChronoUnit
import org.json.JSONException
import org.json.JSONObject

/** A day on the widget: its height next to the others, payments and total. */
class WidgetDay(val height: Double, val payments: Int, val amount: String)

/** What the widget shows on one date, in either size. */
class WidgetView(
    /** "Spent in December". */
    val title: String,
    /** The month's total, "₹28,997". */
    val total: String,
    /** Every day of the month, days to come included. */
    val month: List<WidgetDay>,
    /** Index of today in [month]. */
    val today: Int,
    /** The last seven days, today last. */
    val week: List<WidgetDay>,
)

/**
 * Reads the figures Dart saved for the widget (`widget_snapshot.dart`, which
 * describes the format). The widget never opens the database itself.
 */
object WidgetSnapshot {
    /** Where Flutter keeps preferences, and the snapshot's name in it. */
    const val PREFS = "FlutterSharedPreferences"
    const val KEY = "flutter.widget_snapshot"

    private const val WEEK = 7

    /**
     * The view for [date], or null when there's nothing true to show: Savvo
     * hasn't been opened yet, or not since the month before last.
     */
    fun read(context: Context, date: LocalDate): WidgetView? {
        val json = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null)
        return try {
            json?.let { parse(JSONObject(it), date) }
        } catch (e: JSONException) {
            null
        }
    }

    private fun parse(json: JSONObject, date: LocalDate): WidgetView? {
        val index = ChronoUnit.DAYS.between(LocalDate.parse(json.getString("first")), date).toInt()
        val heights = json.getJSONArray("heights")
        val payments = json.getJSONArray("payments")
        val amounts = json.getJSONArray("amounts")
        fun days(from: Int, count: Int) = (from until from + count).map {
            WidgetDay(heights.getDouble(it), payments.getInt(it), amounts.getString(it))
        }
        val months = json.getJSONArray("months")
        for (i in 0 until months.length()) {
            val month = months.getJSONObject(i)
            val start = month.getInt("start")
            val count = month.getInt("days")
            if (index !in start until start + count) continue
            return WidgetView(
                title = month.getString("title"),
                total = month.getString("total"),
                month = days(start, count),
                today = index - start,
                week = days(index - WEEK + 1, WEEK),
            )
        }
        return null
    }
}
