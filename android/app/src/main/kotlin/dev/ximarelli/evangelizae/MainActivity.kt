package dev.ximarelli.evangelizae

import android.app.Activity
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.HapticFeedbackConstants
import android.view.WindowManager
import androidx.core.content.FileProvider
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel
import java.io.File
import dev.ximarelli.evangelizae.widgets.LiturgyWidgetUpdater
import dev.ximarelli.evangelizae.widgets.WidgetRefreshManager
import dev.ximarelli.evangelizae.widgets.WidgetRefreshScheduler

class MainActivity : FlutterActivity() {
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingExportResult: MethodChannel.Result? = null
    private var pendingExportContent: String? = null
    private var pendingImportResult: MethodChannel.Result? = null

    private var deepLinkSink: EventChannel.EventSink? = null
    private var pendingDeepLink: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val uri = intent.data?.toString()
        if (uri != null) {
            deepLinkSink?.success(uri) ?: run { pendingDeepLink = uri }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.ximarelli.evangelizae/deep_links")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    deepLinkSink = events
                    pendingDeepLink?.let { events?.success(it); pendingDeepLink = null }
                }
                override fun onCancel(arguments: Any?) {
                    deepLinkSink = null
                }
            })
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "setKeepScreenOn" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    runOnUiThread {
                        if (enabled) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                    }
                    result.success(null)
                }

                "canOpenDndSettings" -> result.success(true)

                "isDndActive" -> {
                    val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    val active = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        manager.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL
                    } else {
                        false
                    }
                    result.success(active)
                }

                "openDndSettings" -> {
                    val zenIntent = Intent("android.settings.ZEN_MODE_SETTINGS").apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    try {
                        startActivity(zenIntent)
                    } catch (_: Exception) {
                        val soundIntent = Intent(Settings.ACTION_SOUND_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(soundIntent)
                    }
                    result.success(null)
                }

                "requestNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        val granted = checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) ==
                            PackageManager.PERMISSION_GRANTED
                        if (granted) {
                            result.success(true)
                        } else {
                            pendingPermissionResult = result
                            requestPermissions(
                                arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),
                                REQUEST_NOTIFICATIONS,
                            )
                        }
                    } else {
                        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                        val enabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                            manager.areNotificationsEnabled()
                        } else {
                            true
                        }
                        result.success(enabled)
                    }
                }

                "scheduleDailyReminder" -> {
                    val hour = call.argument<Int>("hour") ?: 7
                    val minute = call.argument<Int>("minute") ?: 0
                    val title = call.argument<String>("title") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    ReminderScheduler.saveAndSchedule(this, hour, minute, title, body)
                    result.success(null)
                }

                "cancelDailyReminder" -> {
                    ReminderScheduler.clearAndCancel(this)
                    result.success(null)
                }

                "performHaptic" -> {
                    val kind = call.argument<String>("kind") ?: "bead"
                    runOnUiThread {
                        val systemHapticsEnabled = try {
                            @Suppress("DEPRECATION")
                            Settings.System.getInt(
                                contentResolver,
                                Settings.System.HAPTIC_FEEDBACK_ENABLED,
                                1,
                            ) != 0
                        } catch (_: Exception) {
                            true
                        }
                        if (!systemHapticsEnabled) return@runOnUiThread
                        val constant = when (kind) {
                            "boundary" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                HapticFeedbackConstants.CONTEXT_CLICK
                            } else {
                                HapticFeedbackConstants.VIRTUAL_KEY
                            }
                            "completion" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                                HapticFeedbackConstants.CONFIRM
                            } else {
                                HapticFeedbackConstants.LONG_PRESS
                            }
                            else -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                                HapticFeedbackConstants.SEGMENT_TICK
                            } else {
                                HapticFeedbackConstants.KEYBOARD_TAP
                            }
                        }
                        window.decorView.performHapticFeedback(constant)
                    }
                    result.success(null)
                }

                "saveJsonExport" -> {
                    val filename = call.argument<String>("filename")?.trim().orEmpty()
                        .ifEmpty { "evangelizae-export.json" }
                    val content = call.argument<String>("content").orEmpty()
                    try {
                        pendingExportResult = result
                        pendingExportContent = content
                        val createIntent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/json"
                            putExtra(Intent.EXTRA_TITLE, filename)
                        }
                        @Suppress("DEPRECATION")
                        startActivityForResult(createIntent, REQUEST_CREATE_EXPORT)
                    } catch (_: Exception) {
                        pendingExportResult = null
                        pendingExportContent = null
                        result.success(false)
                    }
                }

                "shareJsonExport" -> {
                    val filename = call.argument<String>("filename")?.trim().orEmpty()
                        .ifEmpty { "evangelizae-export.json" }
                    val content = call.argument<String>("content").orEmpty()
                    result.success(shareExportFile(filename, content))
                }

                "pickJsonImport" -> {
                    try {
                        pendingImportResult = result
                        val openIntent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                            putExtra(
                                Intent.EXTRA_MIME_TYPES,
                                arrayOf("application/json", "text/plain", "application/octet-stream"),
                            )
                        }
                        @Suppress("DEPRECATION")
                        startActivityForResult(openIntent, REQUEST_OPEN_IMPORT)
                    } catch (_: Exception) {
                        pendingImportResult = null
                        result.success(null)
                    }
                }

                "shareText" -> {
                    val text = call.argument<String>("text")?.trim().orEmpty()
                    val subject = call.argument<String>("subject")?.trim()
                    if (text.isEmpty()) {
                        result.success(false)
                    } else {
                        result.success(sharePlainText(text, subject))
                    }
                }

                "shareImage" -> {
                    val filename = call.argument<String>("filename")?.trim().orEmpty()
                        .ifEmpty { "evangelizae-cartao.png" }
                    val bytes = call.argument<ByteArray>("bytes")
                    val text = call.argument<String>("text")?.trim()
                    val subject = call.argument<String>("subject")?.trim()
                    if (bytes == null || bytes.isEmpty()) {
                        result.success(false)
                    } else {
                        result.success(shareImageFile(filename, bytes, text, subject))
                    }
                }

                "sendNativeFeedback" -> {
                    val subject = call.argument<String>("subject")?.trim().orEmpty()
                    val body = call.argument<String>("body")?.trim().orEmpty()
                    result.success(dispatchNativeFeedback(subject, body))
                }

                "syncHomeWidgetSnapshot" -> {
                    val json = call.argument<String>("json") ?: ""
                    getSharedPreferences(LiturgyWidgetUpdater.PREFS_NAME, Context.MODE_PRIVATE)
                        .edit().putString(LiturgyWidgetUpdater.KEY_SNAPSHOT, json).apply()
                    WidgetRefreshManager.updateAllWidgets(this)
                    WidgetRefreshScheduler.ensureScheduled(this)
                    result.success(null)
                }

                "clearHomeWidgetSnapshot" -> {
                    LiturgyWidgetUpdater.clearBackgroundState(this)
                    WidgetRefreshScheduler.cancelAll(this)
                    getSharedPreferences(LiturgyWidgetUpdater.PREFS_NAME, Context.MODE_PRIVATE)
                        .edit().remove(LiturgyWidgetUpdater.KEY_SNAPSHOT).apply()
                    WidgetRefreshManager.updateAllWidgets(this)
                    result.success(null)
                }

                "configureBackgroundLiturgySync" -> {
                    val rawUrl = call.argument<String>("apiBaseUrl") ?: ""
                    LiturgyWidgetUpdater.saveApiBaseUrl(this, rawUrl)
                    WidgetRefreshScheduler.ensureScheduled(this)
                    result.success(null)
                }

                "consumeBackgroundLiturgyCache" -> {
                    result.success(LiturgyWidgetUpdater.consumeBackgroundLiturgyCache(this))
                }

                "canPinWidgets" -> {
                    result.success(WidgetRefreshManager.canPinWidgets(this))
                }

                "requestPinWidget" -> {
                    val kind = call.argument<String>("kind").orEmpty()
                    result.success(WidgetRefreshManager.pinWidget(this, kind))
                }

                "getInitialDeepLink" -> {
                    val uri = intent?.data?.toString()
                    result.success(uri)
                }

                "getAppVersion" -> result.success(resolveAppVersion())

                "getLocalTimeZone" -> result.success(java.util.TimeZone.getDefault().id)

                "getDeviceDiagnostics" -> {
                    val model = listOf(Build.MANUFACTURER, Build.MODEL)
                        .map { it.orEmpty().trim() }
                        .filter { it.isNotEmpty() }
                        .distinct()
                        .joinToString(" ")
                        .ifEmpty { "Android" }
                    result.success(
                        mapOf(
                            "appVersion" to resolveAppVersion(),
                            "osVersion" to "Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})",
                            "deviceModel" to model,
                        ),
                    )
                }

                "openNotificationSettings" -> {
                    val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                            putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                    } else {
                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                            data = Uri.fromParts("package", packageName, null)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                    }
                    try {
                        startActivity(intent)
                    } catch (_: Exception) {
                        val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                            data = Uri.fromParts("package", packageName, null)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        try {
                            startActivity(fallback)
                        } catch (_: Exception) {
                        }
                    }
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun resolveAppVersion(): String {
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                info.longVersionCode
            } else {
                @Suppress("DEPRECATION")
                info.versionCode.toLong()
            }
            "${info.versionName ?: "1.0.0"}+$code"
        } catch (_: Exception) {
            "1.0.0+1"
        }
    }

    private fun shareExportFile(filename: String, content: String): Boolean {
        return try {
            val dir = File(cacheDir, "exports").apply { mkdirs() }
            val safeName = filename.replace(Regex("[^A-Za-z0-9._-]"), "_")
            val file = File(dir, safeName)
            file.writeText(content, Charsets.UTF_8)
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file,
            )
            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                type = "application/json"
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(Intent.createChooser(sendIntent, filename))
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun shareImageFile(
        filename: String,
        bytes: ByteArray,
        text: String?,
        subject: String?,
    ): Boolean {
        return try {
            val dir = File(cacheDir, "shares").apply { mkdirs() }
            val safeName = filename.replace(Regex("[^A-Za-z0-9._-]"), "_")
            val file = File(dir, safeName)
            file.writeBytes(bytes)
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file,
            )
            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                type = "image/png"
                putExtra(Intent.EXTRA_STREAM, uri)
                if (!text.isNullOrEmpty()) {
                    putExtra(Intent.EXTRA_TEXT, text)
                }
                if (!subject.isNullOrEmpty()) {
                    putExtra(Intent.EXTRA_SUBJECT, subject)
                }
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(Intent.createChooser(sendIntent, subject ?: "Evangelizae"))
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun sharePlainText(text: String, subject: String?): Boolean {
        return try {
            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, text)
                if (!subject.isNullOrEmpty()) {
                    putExtra(Intent.EXTRA_SUBJECT, subject)
                }
            }
            startActivity(Intent.createChooser(sendIntent, subject ?: "Evangelizae"))
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun dispatchNativeFeedback(subject: String, body: String): Boolean {
        val mailUri = Uri.parse(
            "mailto:$FEEDBACK_EMAIL?subject=${Uri.encode(subject)}&body=${Uri.encode(body)}",
        )
        val mailIntent = Intent(Intent.ACTION_SENDTO, mailUri)
        return try {
            if (mailIntent.resolveActivity(packageManager) != null) {
                startActivity(mailIntent)
                true
            } else {
                sharePlainText("$subject\n\n$body", subject)
            }
        } catch (_: Exception) {
            sharePlainText("$subject\n\n$body", subject)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_CREATE_EXPORT) {
            val exportResult = pendingExportResult
            val content = pendingExportContent
            pendingExportResult = null
            pendingExportContent = null
            if (resultCode == Activity.RESULT_OK && data?.data != null && content != null) {
                val ok = try {
                    contentResolver.openOutputStream(data.data!!)?.use { stream ->
                        stream.write(content.toByteArray(Charsets.UTF_8))
                    } != null
                } catch (_: Exception) {
                    false
                }
                exportResult?.success(ok)
            } else {
                exportResult?.success(false)
            }
        } else if (requestCode == REQUEST_OPEN_IMPORT) {
            val importResult = pendingImportResult
            pendingImportResult = null
            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                val text = try {
                    contentResolver.openInputStream(data.data!!)?.bufferedReader(Charsets.UTF_8)?.use {
                        it.readText()
                    }
                } catch (_: Exception) {
                    null
                }
                importResult?.success(text)
            } else {
                importResult?.success(null)
            }
        }
    }

    companion object {
        private const val CHANNEL_NAME = "dev.ximarelli.evangelizae/mobile_ux"
        private const val FEEDBACK_EMAIL = "contato@evangelizae.com"
        private const val REQUEST_NOTIFICATIONS = 4101
        private const val REQUEST_CREATE_EXPORT = 4102
        private const val REQUEST_OPEN_IMPORT = 4103
    }
}
