# savvo_sms

Reads bank SMS from the phone's inbox for Savvo. Android only, and nothing leaves the phone.

It's a plugin, not part of the app's Android code, for one reason: Savvo confirms saved payments from a background
task that runs in its own Flutter engine, and only plugins are available there. Asking for permission and live SMS
need the app's screen, so they stay in the app (`SmsBridge.kt`).

Only business senders (IDs with letters, like `AX-HDFCBK-S`) are returned. Personal messages are never read into the
app.
