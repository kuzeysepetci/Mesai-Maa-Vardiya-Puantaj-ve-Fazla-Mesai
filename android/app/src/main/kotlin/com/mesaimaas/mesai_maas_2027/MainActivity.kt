package com.mesaimaas.mesai_maas_2027

import android.Manifest
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val channelName = "com.mesaimaas/notifications"
    private val reqCodeNotifications = 20271
    private var pendingPermResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkPermission" -> {
                        result.success(hasNotificationPermission())
                    }
                    "requestPermission" -> {
                        if (hasNotificationPermission()) {
                            result.success(true)
                        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            pendingPermResult?.success(false)
                            pendingPermResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                reqCodeNotifications
                            )
                        } else {
                            result.success(false)
                        }
                    }
                    "saveToDownloads" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val fileName = call.argument<String>("fileName") ?: "Mesai_Belge"
                        val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                        if (bytes == null) {
                            result.success(null)
                        } else {
                            result.success(saveFileToDownloads(bytes, fileName, mimeType))
                        }
                    }
                    "openPlayStoreReview" -> {
                        result.success(launchPlayStoreRating())
                    }
                    "updateHomeWidget" -> {
                        val title = call.argument<String>("title") ?: "Bugünkü Vardiya & Net Hakediş"
                        val subtitle = call.argument<String>("subtitle") ?: "Dokunarak puantajı açın"
                        updateWidgetPrefsAndRefresh(title, subtitle)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun saveFileToDownloads(bytes: ByteArray, fileName: String, mimeType: String): String? {
        return try {
            val safeName = fileName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, safeName)
                    put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                    put(MediaStore.MediaColumns.RELATIVE_PATH, "${Environment.DIRECTORY_DOWNLOADS}/MesaiMaas2027")
                }
                val resolver = applicationContext.contentResolver
                val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                if (uri != null) {
                    resolver.openOutputStream(uri)?.use { out ->
                        out.write(bytes)
                        out.flush()
                    }
                    "Downloads/MesaiMaas2027/$safeName"
                } else {
                    null
                }
            } else {
                val dir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: filesDir
                val outFile = File(dir, safeName)
                FileOutputStream(outFile).use { out ->
                    out.write(bytes)
                    out.flush()
                }
                outFile.absolutePath
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun launchPlayStoreRating(): Boolean {
        return try {
            val pkg = applicationContext.packageName
            val marketIntent = Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$pkg")).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (marketIntent.resolveActivity(packageManager) != null) {
                startActivity(marketIntent)
                true
            } else {
                val webIntent = Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse("https://play.google.com/store/apps/details?id=$pkg")
                ).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(webIntent)
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun updateWidgetPrefsAndRefresh(title: String, subtitle: String) {
        try {
            val prefs = getSharedPreferences("mesai_widget_prefs", Context.MODE_PRIVATE)
            prefs.edit()
                .putString("widget_title", title)
                .putString("widget_subtitle", subtitle)
                .apply()

            val manager = AppWidgetManager.getInstance(this)
            val ids = manager.getAppWidgetIds(
                ComponentName(this, MesaiHomeWidgetProvider::class.java)
            )
            if (ids.isNotEmpty()) {
                val intent = Intent(this, MesaiHomeWidgetProvider::class.java).apply {
                    action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                }
                sendBroadcast(intent)
            }
        } catch (_: Exception) {
        }
    }

    private fun hasNotificationPermission(): Boolean {
        val enabledInSettings = NotificationManagerCompat.from(this).areNotificationsEnabled()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val runtimeGranted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
            return enabledInSettings && runtimeGranted
        }
        return enabledInSettings
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == reqCodeNotifications) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED &&
                NotificationManagerCompat.from(this).areNotificationsEnabled()
            pendingPermResult?.success(granted)
            pendingPermResult = null
        }
    }
}
