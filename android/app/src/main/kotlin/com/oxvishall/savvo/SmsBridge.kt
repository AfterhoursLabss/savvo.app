package com.oxvishall.savvo

import android.Manifest
import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Telephony
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.oxvishall.savvo_sms.isBusinessSender
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The parts of bank SMS that need the app's screen: the permission prompt
 * and live messages. The inbox is read by the `savvo_sms` plugin, which also
 * works in the background. Nothing here leaves the phone.
 *
 * Method channel `com.oxvishall.savvo/sms`:
 *  - `requestPermission` → Boolean (shows the system prompt)
 *  - `openAppSettings` → opens Savvo's App info page (where the user can
 *    "Allow restricted settings" and grant SMS when Android blocked the prompt)
 *
 * Event channel `com.oxvishall.savvo/sms_events`: each new SMS while the app is running,
 * as {sender, body, received}.
 *
 * Only messages from business senders (IDs with letters, like "AX-HDFCBK-S")
 * are returned; personal SMS from phone numbers are never read into the app.
 */
class SmsBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        const val PERMISSION_REQUEST = 4101
        private val PERMISSIONS = arrayOf(Manifest.permission.READ_SMS, Manifest.permission.RECEIVE_SMS)
    }

    private val methods = MethodChannel(messenger, "com.oxvishall.savvo/sms")
    private val events = EventChannel(messenger, "com.oxvishall.savvo/sms_events")
    private var pendingPermission: MethodChannel.Result? = null
    private var sink: EventChannel.EventSink? = null
    private var receiver: BroadcastReceiver? = null

    init {
        methods.setMethodCallHandler(this)
        events.setStreamHandler(this)
    }

    private fun granted(): Boolean = PERMISSIONS.all {
        ContextCompat.checkSelfPermission(activity, it) == PackageManager.PERMISSION_GRANTED
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "requestPermission" -> {
                if (granted()) {
                    result.success(true)
                } else if (pendingPermission != null) {
                    result.error("busy", "A permission request is already showing", null)
                } else {
                    pendingPermission = result
                    ActivityCompat.requestPermissions(activity, PERMISSIONS, PERMISSION_REQUEST)
                }
            }
            "openAppSettings" -> {
                val intent = Intent(
                    android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    android.net.Uri.fromParts("package", activity.packageName, null),
                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                activity.startActivity(intent)
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    fun onPermissionResult(ok: Boolean) {
        pendingPermission?.success(ok)
        pendingPermission = null
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        val r = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                val parts = Telephony.Sms.Intents.getMessagesFromIntent(intent) ?: return
                // Long SMS arrive in parts: join them per sender.
                parts.groupBy { it.originatingAddress }.forEach { (address, msgs) ->
                    if (!isBusinessSender(address)) return@forEach
                    sink?.success(
                        mapOf(
                            "sender" to address!!,
                            "body" to msgs.joinToString("") { m -> m.messageBody ?: "" },
                            "received" to (msgs.firstOrNull()?.timestampMillis ?: System.currentTimeMillis()),
                        ),
                    )
                }
            }
        }
        val filter = IntentFilter(Telephony.Sms.Intents.SMS_RECEIVED_ACTION)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            activity.registerReceiver(r, filter, Context.RECEIVER_EXPORTED)
        } else {
            activity.registerReceiver(r, filter)
        }
        receiver = r
    }

    override fun onCancel(arguments: Any?) {
        receiver?.let { runCatching { activity.unregisterReceiver(it) } }
        receiver = null
        sink = null
    }

    fun dispose() {
        onCancel(null)
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
    }
}
