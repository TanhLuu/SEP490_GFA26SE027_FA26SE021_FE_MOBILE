package vn.bizconnect.bizconnect_mobile

import android.app.NotificationChannel
import android.app.NotificationManager
import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var paymentReturn: PaymentReturnBridge
    private lateinit var paymentBrowser: PaymentBrowser
    private var attachmentResult: MethodChannel.Result? = null
    private var cameraFile: File? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        paymentReturn = PaymentReturnBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        paymentBrowser = PaymentBrowser(this, flutterEngine.dartExecutor.binaryMessenger)
        DocumentProtection(this, flutterEngine.dartExecutor.binaryMessenger)
        // Chat attachments: the camera, the photo album (system photo picker) and Google Drive.
        // Device files keep using the file_picker plugin.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vn.bizconnect/attachment-picker")
            .setMethodCallHandler { call, result ->
                if (attachmentResult != null) {
                    result.error("busy", null, null)
                    return@setMethodCallHandler
                }
                if (call.method == "camera") {
                    attachmentResult = result
                    // The app declares CAMERA (QR scanning), so Android requires it before a capture too.
                    if (checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) openCamera()
                    else requestPermissions(arrayOf(Manifest.permission.CAMERA), CAMERA_PERMISSION_REQUEST)
                    return@setMethodCallHandler
                }
                val intent = when (call.method) {
                    "album" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        Intent(MediaStore.ACTION_PICK_IMAGES).apply { type = "image/*" }
                    } else {
                        Intent(Intent.ACTION_PICK, MediaStore.Images.Media.EXTERNAL_CONTENT_URI)
                    }
                    "drive" -> Intent(Intent.ACTION_GET_CONTENT).apply {
                        type = "*/*"
                        addCategory(Intent.CATEGORY_OPENABLE)
                        val mimeTypes = call.argument<List<String>>("mimeTypes")
                        if (!mimeTypes.isNullOrEmpty()) putExtra(Intent.EXTRA_MIME_TYPES, mimeTypes.toTypedArray())
                        setPackage(GOOGLE_DRIVE)
                    }
                    else -> {
                        result.notImplemented()
                        return@setMethodCallHandler
                    }
                }
                try {
                    attachmentResult = result
                    startActivityForResult(intent, ATTACHMENT_REQUEST)
                } catch (_: ActivityNotFoundException) {
                    attachmentResult = null
                    result.error("unavailable", null, null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vn.bizconnect/login-device")
            .setMethodCallHandler { call, result ->
                if (call.method != "metadata") {
                    result.notImplemented()
                } else {
                    val manufacturer = Build.MANUFACTURER.trim().replaceFirstChar { it.uppercase() }
                    val model = Build.MODEL.trim()
                    val name = if (model.startsWith(manufacturer, ignoreCase = true)) model
                        else "$manufacturer $model".trim()
                    result.success(mapOf("name" to name, "platform" to "Android ${Build.VERSION.RELEASE}"))
                }
            }
    }

    private fun openCamera() {
        val result = attachmentResult ?: return
        try {
            val folder = File(cacheDir, "chat_camera").apply { mkdirs() }
            folder.listFiles()?.forEach { it.delete() } // only the latest capture is kept
            val file = File(folder, "anh-${System.currentTimeMillis()}.jpg")
            cameraFile = file
            val uri = FileProvider.getUriForFile(this, "$packageName.attachments", file)
            val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                putExtra(MediaStore.EXTRA_OUTPUT, uri)
                addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivityForResult(intent, CAMERA_REQUEST)
        } catch (_: Exception) {
            attachmentResult = null
            cameraFile = null
            result.error("camera_unavailable", null, null)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        paymentBrowser.close()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        paymentReturn.accept(intent)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != CAMERA_PERMISSION_REQUEST) return
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            openCamera()
        } else {
            val result = attachmentResult ?: return
            attachmentResult = null
            result.error("camera_denied", null, null)
        }
    }

    @Deprecated("Flutter still delivers activity results here")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != ATTACHMENT_REQUEST && requestCode != CAMERA_REQUEST) return
        val result = attachmentResult ?: return
        attachmentResult = null
        val captured = cameraFile
        cameraFile = null
        val uri: Uri? = if (requestCode == CAMERA_REQUEST) {
            if (captured != null && captured.length() > 0) Uri.fromFile(captured) else null
        } else data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        Thread {
            try {
                var name = if (requestCode == CAMERA_REQUEST) captured!!.name else "tep"
                var size = if (requestCode == CAMERA_REQUEST) captured!!.length() else -1L
                if (requestCode == ATTACHMENT_REQUEST) contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)
                    ?.use { cursor ->
                        if (cursor.moveToFirst()) {
                            if (!cursor.isNull(0)) name = cursor.getString(0)
                            if (!cursor.isNull(1)) size = cursor.getLong(1)
                        }
                    }
                // Too large files are not read; the app reports the size limit.
                val bytes = if (size > MAX_ATTACHMENT_BYTES) null
                    else contentResolver.openInputStream(uri)?.use { it.readBytes() }
                val reply = mapOf("name" to name, "size" to (bytes?.size?.toLong() ?: size), "bytes" to bytes)
                runOnUiThread { result.success(reply) }
            } catch (error: Exception) {
                runOnUiThread { result.error("read_failed", error.message, null) }
            }
        }.start()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // One channel per kind of notification (ids match the Notification service), so people can
            // mute a kind in Android settings while keeping the others.
            val manager = getSystemService(NotificationManager::class.java)
            listOf(
                Triple("bizconnect_messages", "Tin nhắn giao thương", NotificationManager.IMPORTANCE_HIGH),
                Triple("bizconnect_meetings", "Lịch hẹn", NotificationManager.IMPORTANCE_HIGH),
                Triple("bizconnect_connections", "Kết nối & giới thiệu", NotificationManager.IMPORTANCE_DEFAULT),
                Triple("bizconnect_membership", "Hội viên & gói", NotificationManager.IMPORTANCE_DEFAULT),
                Triple("bizconnect_community", "Cộng đồng & sự kiện", NotificationManager.IMPORTANCE_DEFAULT),
                Triple("bizconnect_activity", "Tài khoản & hỗ trợ", NotificationManager.IMPORTANCE_DEFAULT),
            ).forEach { (id, name, importance) ->
                manager.createNotificationChannel(NotificationChannel(id, name, importance))
            }
        }
    }

    private companion object {
        const val ATTACHMENT_REQUEST = 7301
        const val CAMERA_REQUEST = 7302
        const val CAMERA_PERMISSION_REQUEST = 7303
        const val GOOGLE_DRIVE = "com.google.android.apps.docs"
        const val MAX_ATTACHMENT_BYTES = 10L * 1024 * 1024
    }
}
