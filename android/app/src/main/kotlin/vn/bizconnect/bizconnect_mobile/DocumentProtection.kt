package vn.bizconnect.bizconnect_mobile

import android.app.Activity
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class DocumentProtection(activity: Activity, messenger: BinaryMessenger) {
    private val leases = mutableSetOf<String>()
    init {
        MethodChannel(messenger, "vn.bizconnect/document-protection").setMethodCallHandler { call, result ->
            val token = call.argument<String>("token")
            if (token.isNullOrBlank() || token.length > 100) {
                result.error("invalid_token", null, null)
                return@setMethodCallHandler
            }
            when (call.method) {
                "acquire" -> leases.add(token)
                "release" -> leases.remove(token)
                else -> { result.notImplemented(); return@setMethodCallHandler }
            }
            if (leases.isNotEmpty()) activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            else activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            result.success(true)
        }
    }
}
