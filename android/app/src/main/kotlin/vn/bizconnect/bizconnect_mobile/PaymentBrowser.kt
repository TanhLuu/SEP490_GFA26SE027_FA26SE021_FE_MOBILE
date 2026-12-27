package vn.bizconnect.bizconnect_mobile

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.browser.customtabs.CustomTabsClient
import androidx.browser.customtabs.CustomTabsIntent
import androidx.browser.customtabs.CustomTabsServiceConnection
import androidx.browser.customtabs.CustomTabsSession
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Opens PayOS in a browser tab over the app, with a session that tells the browser which app opened it.
 * PayOS goes to the return address by itself, without a tap; a browser follows such a jump into an app only
 * when that app opened the tab. Answers false when no session could be made, so the caller opens it plainly.
 */
class PaymentBrowser(private val activity: Activity, messenger: BinaryMessenger) {
    private val main = Handler(Looper.getMainLooper())
    private var connection: CustomTabsServiceConnection? = null

    init {
        MethodChannel(messenger, "vn.bizconnect/payment-browser").setMethodCallHandler { call, result ->
            val page = (call.arguments as? String)?.let(Uri::parse)
            if (call.method != "open") result.notImplemented()
            else if (page?.scheme != "https") result.success(false)
            else open(page, result)
        }
    }

    private fun open(page: Uri, result: MethodChannel.Result) {
        close()
        val browser = CustomTabsClient.getPackageName(activity, null) ?: return result.success(false)
        var answered = false
        fun answer(session: CustomTabsSession?) {
            if (answered) return
            answered = true
            main.removeCallbacksAndMessages(null)
            result.success(session != null && launch(session, page))
        }
        val opening = object : CustomTabsServiceConnection() {
            override fun onCustomTabsServiceConnected(name: ComponentName, client: CustomTabsClient) =
                answer(client.newSession(null))
            override fun onServiceDisconnected(name: ComponentName) = Unit
        }
        // Kept until the next payment: the browser forgets the session when the connection ends.
        connection = opening
        if (CustomTabsClient.bindCustomTabsService(activity.applicationContext, browser, opening))
            main.postDelayed({ answer(null) }, CONNECT_TIMEOUT_MS)
        else answer(null)
    }

    private fun launch(session: CustomTabsSession, page: Uri): Boolean = try {
        CustomTabsIntent.Builder(session).setShowTitle(true).build().launchUrl(activity, page)
        true
    } catch (_: ActivityNotFoundException) {
        false
    }

    fun close() {
        val current = connection ?: return
        connection = null
        try {
            activity.applicationContext.unbindService(current)
        } catch (_: IllegalArgumentException) {
            // The browser was never connected.
        }
    }

    private companion object {
        const val CONNECT_TIMEOUT_MS = 2000L
    }
}
