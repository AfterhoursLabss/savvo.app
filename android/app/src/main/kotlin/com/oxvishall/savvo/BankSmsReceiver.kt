package com.oxvishall.savvo

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import androidx.work.Data
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequest
import androidx.work.WorkManager
import com.oxvishall.savvo_sms.isBusinessSender
import dev.fluttercommunity.workmanager.BackgroundWorker
import java.util.concurrent.TimeUnit

/**
 * Notices bank SMS while Savvo is closed, so the "saved" notification also
 * works then. It only starts the two-minute wait: the message isn't kept or
 * passed on. When the wait is over, Dart (`background.dart`) reads the inbox,
 * logs the payments and shows one notification.
 *
 * Another SMS starts the wait over, also when Dart started it.
 */
class BankSmsReceiver : BroadcastReceiver() {
    companion object {
        /** Same as `confirmSavedTask` in background.dart. */
        private const val TASK = "savvo-confirm-saved"

        /** Same as `savedConfirmationDelay` in saved_confirmation.dart. */
        private const val DELAY_MINUTES = 2L

        /**
         * Payments have an amount; most other messages don't. The same
         * ways of writing it as sms_parser.dart: "Rs 250", Union Bank's
         * "Rs:250", UCO Bank's "Rs..50", and SBI's "debited by 250.0".
         */
        private val AMOUNT = Regex(
            """(?:\brs\.?|\binr|₹)\s*:?\s*\.?\d|\b(?:debited|credited)\s+(?:by|for|with)\s+\d""",
            RegexOption.IGNORE_CASE,
        )
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        if (!isWanted(context)) return
        val parts = Telephony.Sms.Intents.getMessagesFromIntent(intent) ?: return
        val money = parts.groupBy { it.originatingAddress }.any { (sender, messages) ->
            isBusinessSender(sender) &&
                AMOUNT.containsMatchIn(messages.joinToString("") { it.messageBody ?: "" })
        }
        if (!money) return
        val work = OneTimeWorkRequest.Builder(BackgroundWorker::class.java)
            .setInputData(Data.Builder().putString(BackgroundWorker.DART_TASK_KEY, TASK).build())
            .setInitialDelay(DELAY_MINUTES, TimeUnit.MINUTES)
            .build()
        WorkManager.getInstance(context)
            .enqueueUniqueWork(TASK, ExistingWorkPolicy.REPLACE, work)
    }

    /** The user's choices, as Dart's SettingsStore saves them. */
    private fun isWanted(context: Context): Boolean {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        return prefs.getBoolean("flutter.sms_enabled", false) &&
            prefs.getBoolean("flutter.confirm_saved_payments", true)
    }
}
