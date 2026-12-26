package com.oxvishall.savvo

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException

/** Lets the app a card is sent to read that one picture, and nothing else. */
class CardFileProvider : FileProvider()

/**
 * Sends a card the user chose to share straight to an app they have, or saves
 * it to their pictures. Nothing here runs unless they tap it.
 *
 * Method channel `com.oxvishall.savvo/share`:
 *  - `targets` → `{"canSave": true, "apps": [{"id", "label", "icon"}]}`, the
 *    apps from [APPS] that are installed, with their own name and icon (PNG)
 *  - `send` `{"app", "png", "name", "text"}` → whether that app opened
 *  - `save` `{"png", "name"}` → whether it's in Pictures/Savvo
 */
class ShareBridge(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "com.oxvishall.savvo/share")

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "targets" -> result.success(mapOf("canSave" to CAN_SAVE, "apps" to installed()))
                "send" -> result.success(send(call))
                "save" -> result.success(save(call))
                else -> result.notImplemented()
            }
        }
    }

    private fun installed(): List<Map<String, Any>> {
        val pm = activity.packageManager
        return APPS.mapNotNull { (id, name) ->
            try {
                val info = pm.getApplicationInfo(name, 0)
                // Switched off by the user: there, but it can't be opened.
                if (!info.enabled) return@mapNotNull null
                mapOf(
                    "id" to id,
                    "label" to pm.getApplicationLabel(info).toString(),
                    "icon" to png(pm.getApplicationIcon(info)),
                )
            } catch (_: PackageManager.NameNotFoundException) {
                null
            }
        }
    }

    private fun png(icon: Drawable): ByteArray {
        val bitmap = Bitmap.createBitmap(ICON, ICON, Bitmap.Config.ARGB_8888)
        icon.setBounds(0, 0, ICON, ICON)
        icon.draw(Canvas(bitmap))
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        bitmap.recycle()
        return out.toByteArray()
    }

    private fun send(call: MethodCall): Boolean {
        val app = APPS[call.argument<String>("app")] ?: return false
        val png = call.argument<ByteArray>("png") ?: return false
        val name = call.argument<String>("name") ?: return false
        return try {
            val dir = File(activity.cacheDir, "cards").apply { mkdirs() }
            // Older ones have been read by now.
            val old = System.currentTimeMillis() - 60 * 60 * 1000
            dir.listFiles()?.filter { it.lastModified() < old }?.forEach { it.delete() }
            val file = File(dir, "$name.png").apply { writeBytes(png) }
            val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.cards", file)
            activity.startActivity(
                Intent(Intent.ACTION_SEND).apply {
                    setPackage(app)
                    type = "image/png"
                    putExtra(Intent.EXTRA_STREAM, uri)
                    putExtra(Intent.EXTRA_TEXT, call.argument<String>("text"))
                    clipData = ClipData.newRawUri(null, uri)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                },
            )
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: IOException) {
            false
        }
    }

    private fun save(call: MethodCall): Boolean {
        val png = call.argument<ByteArray>("png") ?: return false
        val name = call.argument<String>("name") ?: return false
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return false
        val resolver = activity.contentResolver
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, "$name.png")
            put(MediaStore.Images.Media.MIME_TYPE, "image/png")
            put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/Savvo")
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: return false
        return try {
            resolver.openOutputStream(uri)?.use { it.write(png) } ?: throw IOException("no stream")
            values.clear()
            values.put(MediaStore.Images.Media.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            true
        } catch (_: IOException) {
            resolver.delete(uri, null, null)
            false
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }

    private companion object {
        /** Where cards can go directly. Each is also under <queries> in the manifest. */
        val APPS = linkedMapOf(
            "whatsapp" to "com.whatsapp",
            "whatsapp_business" to "com.whatsapp.w4b",
            "instagram" to "com.instagram.android",
            "x" to "com.twitter.android",
            "facebook" to "com.facebook.katana",
        )

        /** Icon size in pixels. */
        const val ICON = 144

        /** Older phones would need a storage permission for it. */
        val CAN_SAVE = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q
    }
}
