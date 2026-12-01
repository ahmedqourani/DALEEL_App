package com.swapit.swap_app

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private val notificationChannel = "dalil_chats"
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dalil/notifications")
        channel!!.setMethodCallHandler { call, result ->
            val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
            when (call.method) {
                "createChannel" -> { createChannel(manager); result.success(null) }
                "requestPermission" -> {
                    if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 207)
                    }
                    result.success(null)
                }
                "initialChat" -> {
                    result.success(intent.getStringExtra("dalilChatId"))
                    intent.removeExtra("dalilChatId")
                }
                "clear" -> { manager.cancelAll(); result.success(null) }
                "show" -> {
                    createChannel(manager)
                    if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                        result.success(false)
                    } else {
                        val chatId = call.argument<String>("chatId") ?: ""
                        val tap = Intent(this, MainActivity::class.java).apply {
                            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                            putExtra("dalilChatId", chatId)
                        }
                        val pending = PendingIntent.getActivity(this, chatId.hashCode(), tap, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, notificationChannel) else Notification.Builder(this)
                        val notification = builder.setSmallIcon(com.swapit.swap_app.R.drawable.ic_notification)
                            .setContentTitle(call.argument<String>("title") ?: "دليل")
                            .setContentText(call.argument<String>("body") ?: "رسالة جديدة")
                            .setStyle(Notification.BigTextStyle().bigText(call.argument<String>("body")))
                            .setContentIntent(pending).setAutoCancel(true)
                            .setCategory(Notification.CATEGORY_MESSAGE)
                            .setVisibility(Notification.VISIBILITY_PRIVATE)
                            .setPriority(Notification.PRIORITY_HIGH).build()
                        manager.notify(chatId.hashCode(), notification)
                        result.success(true)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
    private fun createChannel(manager: NotificationManager) {
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(NotificationChannel(notificationChannel, "رسائل دليل", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "تنبيهات المحادثات أثناء تشغيل التطبيق"
            })
        }
    }
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.getStringExtra("dalilChatId")?.let {
            channel?.invokeMethod("openChat", it)
            intent.removeExtra("dalilChatId")
        }
    }
}
