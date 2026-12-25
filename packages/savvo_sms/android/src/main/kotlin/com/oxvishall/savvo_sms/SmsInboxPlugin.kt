package com.oxvishall.savvo_sms

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.provider.Telephony
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/** True for business sender IDs (contain letters), false for phone numbers. */
fun isBusinessSender(address: String?): Boolean =
    address != null && address.any { it.isLetter() }

/**
 * Reads bank SMS from the inbox for the Dart side. Nothing here leaves the
 * phone, and personal SMS (from phone numbers) are never read into the app.
 *
 * Method channel `com.oxvishall.savvo/sms_inbox`:
 *  - `hasPermission` → Boolean
 *  - `read` {sinceMillis: Long, limit: Int} → List of {sender, body, received}
 */
class SmsInboxPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.oxvishall.savvo/sms_inbox")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    private fun granted(): Boolean =
        context.checkSelfPermission(Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasPermission" -> result.success(granted())
            "read" -> {
                if (!granted()) {
                    result.error("permission", "SMS permission not granted", null)
                    return
                }
                val since = (call.argument<Number>("sinceMillis") ?: 0).toLong()
                val limit = (call.argument<Number>("limit") ?: 5000).toInt()
                // Content queries can be slow on big inboxes: run off the UI thread.
                val main = Handler(Looper.getMainLooper())
                thread {
                    try {
                        val list = read(since, limit)
                        main.post { result.success(list) }
                    } catch (e: Exception) {
                        main.post { result.error("read", e.message, null) }
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun read(sinceMillis: Long, limit: Int): List<Map<String, Any>> {
        val out = ArrayList<Map<String, Any>>()
        val cursor = context.contentResolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            arrayOf(Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE),
            "${Telephony.Sms.DATE} > ?",
            arrayOf(sinceMillis.toString()),
            "${Telephony.Sms.DATE} DESC",
        ) ?: return out
        cursor.use {
            val a = it.getColumnIndexOrThrow(Telephony.Sms.ADDRESS)
            val b = it.getColumnIndexOrThrow(Telephony.Sms.BODY)
            val d = it.getColumnIndexOrThrow(Telephony.Sms.DATE)
            while (it.moveToNext() && out.size < limit) {
                val address = it.getString(a)
                if (!isBusinessSender(address)) continue
                out.add(
                    mapOf(
                        "sender" to address,
                        "body" to (it.getString(b) ?: ""),
                        "received" to it.getLong(d),
                    ),
                )
            }
        }
        return out
    }
}
