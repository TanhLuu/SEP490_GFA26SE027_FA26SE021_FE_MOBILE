package vn.bizconnect.bizconnect_mobile

import android.app.Activity
import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class PaymentReturnBridge(activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "vn.bizconnect/payment-return")
    private var ready = false
    private var initial = trusted(activity.intent)

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method == "initial") {
                ready = true
                result.success(initial)
                initial = null
            } else result.notImplemented()
        }
    }

    fun accept(intent: Intent) {
        val uri = trusted(intent) ?: return
        if (ready) channel.invokeMethod("returned", uri) else initial = uri
    }

    private fun trusted(intent: Intent?): String? {
        val uri = intent?.data ?: return null
        if (intent.action != Intent.ACTION_VIEW || uri.scheme != "https" || uri.host != "bizsep490.xyz" ||
            uri.port != -1 || uri.userInfo != null || uri.fragment != null ||
            uri.path !in listOf("/payment/mobile/return", "/payment/mobile/cancel")) return null
        val ids = uri.getQueryParameters("paymentIntentId")
        if (ids.size != 1 || !ids[0].matches(Regex("^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$"))) return null
        return uri.toString()
    }
}
