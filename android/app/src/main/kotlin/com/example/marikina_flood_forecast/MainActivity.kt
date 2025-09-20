package com.example.marikina_flood_forecast

import android.app.Activity
import android.content.Intent
import android.media.RingtoneManager
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.marikina_flood_forecast/ringtone_picker"
    private val REQ_CODE_RINGTONE = 1001
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickSound" -> {
                        if (pendingResult != null) {
                            result.error("busy", "Another picker request is in progress", null)
                            return@setMethodCallHandler
                        }
                        pendingResult = result
                        val existingUri: String? = call.argument("existingUri")
                        val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                            putExtra(
                                RingtoneManager.EXTRA_RINGTONE_TYPE,
                                RingtoneManager.TYPE_NOTIFICATION
                            )
                            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
                            putExtra(
                                RingtoneManager.EXTRA_RINGTONE_TITLE,
                                "Select notification sound"
                            )
                            if (existingUri != null) {
                                putExtra(
                                    RingtoneManager.EXTRA_RINGTONE_EXISTING_URI,
                                    Uri.parse(existingUri)
                                )
                            }
                        }
                        startActivityForResult(intent, REQ_CODE_RINGTONE)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == REQ_CODE_RINGTONE) {
            val result = pendingResult ?: return
            pendingResult = null

            if (resultCode == Activity.RESULT_OK && data != null) {
                val pickedUri: Uri? =
                    data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
                if (pickedUri != null) {
                    val ringtone = RingtoneManager.getRingtone(this, pickedUri)
                    val title = ringtone?.getTitle(this) ?: "Selected sound"
                    val response = hashMapOf(
                        "uri" to pickedUri.toString(),
                        "title" to title
                    )
                    result.success(response)
                } else {
                    result.success(null)
                }
            } else {
                result.success(null)
            }
        }
    }
}
