package com.oxvishall.savvo

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject

/**
 * Reads payment notifications from UPI and bank apps (Google Pay, PhonePe,
 * Paytm…), for small payments the bank sends no SMS about.
 *
 * Only apps in [PAYMENT_APPS] are looked at, and only notifications that
 * mention an amount are kept, in a small private queue on the phone until
 * the app has saved them ([peek], then [ack]). Nothing else is stored and nothing leaves
 * the phone. The Dart side (lib/features/notifications) decides which ones
 * are payments; the rest are dropped.
 */
class PaymentNotificationListener : NotificationListenerService() {

    companion object {
        /**
         * Package names of payment apps. Keep in sync with `paymentApps` in
         * lib/features/notifications/payment_apps.dart.
         */
        val PAYMENT_APPS = setOf(
            "com.google.android.apps.nbu.paisa.user", // Google Pay
            "com.phonepe.app",
            "net.one97.paytm",
            "in.org.npci.upiapp", // BHIM
            "in.amazon.mShop.android.shopping", // Amazon Pay
            "com.mobikwik_new",
            "com.freecharge.android",
            "com.dreamplug.androidapp", // CRED
            "money.super.payments",
            "com.naviapp",
            "com.snapwork.hdfc", // HDFC Bank
            "com.sbi.lotusintouch", // YONO SBI
            "com.sbi.upi", // BHIM SBI Pay
            "com.csam.icici.bank.imobile", // ICICI iMobile
            "com.axis.mobile",
            "com.msf.kbank.mobile", // Kotak
            "com.idfcfirstbank.optimus",
        )

        private val MONEY = Regex("(₹|\\brs\\.?|\\binr)\\s*\\d", RegexOption.IGNORE_CASE)
        private const val PREFS = "savvo_payment_notifications"
        private const val KEY = "queue"
        private const val MAX = 300
        private const val SEEN = "seen"
        private const val MAX_SEEN = 500

        /** Called (on any thread) after a notification is queued. */
        @Volatile
        var onQueued: (() -> Unit)? = null

        /**
         * Queued notifications, oldest first. They stay queued until [ack]
         * says the app saved them, so a failed import loses nothing.
         */
        @Synchronized
        fun peek(context: Context): List<Map<String, Any>> {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val array = JSONArray(prefs.getString(KEY, "[]"))
            return (0 until array.length()).map { i ->
                val o = array.getJSONObject(i)
                mapOf(
                    // Alerts queued by an older version have no id.
                    "id" to o.optString("id"),
                    "package" to o.getString("package"),
                    "key" to o.getString("key"),
                    "title" to o.getString("title"),
                    "text" to o.getString("text"),
                    "posted" to o.getLong("posted"),
                )
            }
        }

        /**
         * Removes the notifications with these [ids] (ones [peek] returned
         * and the app saved). By id, so ones queued or trimmed meanwhile
         * are never removed by mistake.
         */
        @Synchronized
        fun ack(context: Context, ids: Collection<String>) {
            val done = ids.toSet()
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val array = JSONArray(prefs.getString(KEY, "[]"))
            val kept = JSONArray()
            for (i in 0 until array.length()) {
                val o = array.getJSONObject(i)
                if (o.optString("id") !in done) kept.put(o)
            }
            prefs.edit().putString(KEY, kept.toString()).apply()
        }

        /**
         * Queues [item] unless a notification with the same [id] was queued
         * before. Android hands over every active notification again when
         * the listener reconnects (reboot, update, access toggled); without
         * this, a payment the user deleted would come back.
         */
        @Synchronized
        private fun enqueue(context: Context, id: String, item: JSONObject): Boolean {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val seen = JSONArray(prefs.getString(SEEN, "[]"))
            for (i in 0 until seen.length()) {
                if (seen.getString(i) == id) return false
            }
            seen.put(id)
            val keptSeen = JSONArray()
            for (i in maxOf(0, seen.length() - MAX_SEEN) until seen.length()) {
                keptSeen.put(seen.get(i))
            }
            val array = JSONArray(prefs.getString(KEY, "[]"))
            array.put(item.put("id", id))
            // Keep the newest MAX if the app isn't opened for a long time.
            val start = maxOf(0, array.length() - MAX)
            val kept = JSONArray()
            for (i in start until array.length()) kept.put(array.get(i))
            prefs.edit()
                .putString(KEY, kept.toString())
                .putString(SEEN, keptSeen.toString())
                .apply()
            return true
        }
    }

    override fun onListenerConnected() {
        // Payments notified before access was granted, still in the shade.
        runCatching { activeNotifications?.forEach { handle(it) } }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        handle(sbn)
    }

    private fun handle(sbn: StatusBarNotification) {
        if (sbn.packageName !in PAYMENT_APPS) return
        val n = sbn.notification ?: return
        if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        val extras = n.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val text = (
            extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
                ?: extras.getCharSequence(Notification.EXTRA_TEXT)
            )?.toString() ?: ""
        if (!MONEY.containsMatchIn("$title $text")) return
        val posted = if (n.`when` > 0) n.`when` else sbn.postTime
        val id = "${sbn.packageName}|${sbn.key}|$posted|$title|$text"
        val queued = enqueue(
            applicationContext,
            id,
            JSONObject()
                .put("package", sbn.packageName)
                .put("key", sbn.key ?: "")
                .put("title", title)
                .put("text", text)
                .put("posted", posted),
        )
        if (queued) onQueued?.invoke()
    }
}
