package vn.bizconnect.bizconnect_mobile

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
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
}
