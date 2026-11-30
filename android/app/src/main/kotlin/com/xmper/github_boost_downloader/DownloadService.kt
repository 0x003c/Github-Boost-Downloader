package com.xmper.github_boost_downloader

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

/**
 * 下载保活前台服务：下载/暂停时显示常驻通知，并提供暂停/继续与停止操作。
 */
class DownloadService : Service() {

    override fun onCreate() {
        super.onCreate()
        createChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // 通知栏按钮动作：转换成 Flutter 侧约定的 pause / resume / stop
        when (intent?.action) {
            ACTION_PAUSE -> {
                actionListener?.invoke("pause")
                return START_NOT_STICKY
            }
            ACTION_RESUME -> {
                actionListener?.invoke("resume")
                return START_NOT_STICKY
            }
            ACTION_STOP -> {
                actionListener?.invoke("stop")
                return START_NOT_STICKY
            }
        }
        val title = intent?.getStringExtra(EXTRA_TITLE) ?: "GitHub Boost"
        val text = intent?.getStringExtra(EXTRA_TEXT) ?: ""
        val progress = intent?.getIntExtra(EXTRA_PROGRESS, 0) ?: 0
        val paused = intent?.getBooleanExtra(EXTRA_PAUSED, false) ?: false
        startForeground(NOTIFICATION_ID, buildNotification(title, text, progress, paused))
        return START_NOT_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun buildNotification(
        title: String,
        text: String,
        progress: Int,
        paused: Boolean,
    ): Notification {
        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(text)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setProgress(100, progress.coerceIn(0, 100), false)
            .addAction(
                if (paused) android.R.drawable.ic_media_play else android.R.drawable.ic_media_pause,
                if (paused) "继续" else "暂停",
                actionIntent(if (paused) ACTION_RESUME else ACTION_PAUSE, 11),
            )
            .addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                "停止",
                actionIntent(ACTION_STOP, 12),
            )
        return builder.build()
    }

    private fun actionIntent(action: String, requestCode: Int): PendingIntent {
        val intent = Intent(this, DownloadService::class.java).setAction(action)
        return PendingIntent.getService(
            this,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "下载通知",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "显示 GitHub 加速下载进度"
                setShowBadge(false)
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(channel)
        }
    }

    companion object {
        private const val CHANNEL_ID = "gbd_download"
        private const val NOTIFICATION_ID = 1001
        private const val EXTRA_TITLE = "title"
        private const val EXTRA_TEXT = "text"
        private const val EXTRA_PROGRESS = "progress"
        private const val EXTRA_PAUSED = "paused"
        private const val ACTION_PAUSE = "com.xmper.github_boost_downloader.PAUSE"
        private const val ACTION_RESUME = "com.xmper.github_boost_downloader.RESUME"
        private const val ACTION_STOP = "com.xmper.github_boost_downloader.STOP"

        /** 通知栏操作回调：由 MainActivity 转发给 Flutter。 */
        @Volatile
        var actionListener: ((String) -> Unit)? = null

        fun update(
            context: Context,
            title: String,
            text: String,
            progress: Int,
            paused: Boolean = false,
        ) {
            val intent = Intent(context, DownloadService::class.java).apply {
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_TEXT, text)
                putExtra(EXTRA_PROGRESS, progress)
                putExtra(EXTRA_PAUSED, paused)
            }
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (_: Exception) {
                // 前台服务被系统限制时忽略，下载仍在进行
            }
        }

        fun stop(context: Context) {
            try {
                context.stopService(Intent(context, DownloadService::class.java))
            } catch (_: Exception) {
                // 忽略
            }
        }
    }
}
