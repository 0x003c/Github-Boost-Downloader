package com.xmper.github_boost_downloader

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.Settings
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.FileProvider
import androidx.webkit.ProxyConfig
import androidx.webkit.ProxyController
import androidx.webkit.WebViewFeature
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.InputStream
import java.util.concurrent.Executor

class MainActivity : FlutterActivity() {

    private var pendingLink: String? = null
    private var eventSink: EventChannel.EventSink? = null
    private var pendingPickResult: MethodChannel.Result? = null
    private var platformChannel: MethodChannel? = null

    /** 等待「安装未知应用」授权后自动继续安装的 APK。 */
    private var pendingInstall: File? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pendingLink = extractLink(intent)
    }

    /** 首次启动时请求通知权限（Android 13+），之后不再重复弹窗。 */
    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        val prefs = getSharedPreferences(PREFS_NAME, MODE_PRIVATE)
        if (prefs.getBoolean(KEY_NOTIFICATION_REQUESTED, false)) return
        prefs.edit().putBoolean(KEY_NOTIFICATION_REQUESTED, true).apply()
        try {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                REQUEST_NOTIFICATIONS,
            )
        } catch (error: Throwable) {
            Log.w(DNS_TAG, "request notifications failed", error)
        }
    }

    override fun onResume() {
        super.onResume()
        requestNotificationPermissionIfNeeded()
        // 用户从「安装未知应用」授权页返回时，若已授权则直接拉起安装器。
        val pending = pendingInstall ?: return
        val allowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            packageManager.canRequestPackageInstalls()
        if (allowed) {
            pendingInstall = null
            startInstaller(pending)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val link = extractLink(intent)
        if (!link.isNullOrEmpty()) {
            pendingLink = link
            eventSink?.success(link)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val channel = MethodChannel(messenger, CHANNEL)
        platformChannel = channel
        // 通知栏「暂停/继续/停止」按钮的回调转发给 Flutter。
        DownloadService.actionListener = { action ->
            runOnUiThread {
                platformChannel?.invokeMethod("downloadAction", mapOf("action" to action))
            }
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialLink" -> {
                    result.success(pendingLink)
                    pendingLink = null
                }
                "pickDownloadTree" -> launchTreePicker(result)
                "saveToTree" -> {
                    val treeUri = call.argument<String>("treeUri")
                    val filePath = call.argument<String>("filePath")
                    val fileName = call.argument<String>("fileName") ?: "download.bin"
                    val mimeType =
                        call.argument<String>("mimeType") ?: "application/octet-stream"
                    val saved = if (treeUri == null || filePath == null) {
                        null
                    } else {
                        saveToTree(treeUri, filePath, fileName, mimeType)
                    }
                    result.success(saved)
                }
                "exportToDownloads" -> {
                    val filePath = call.argument<String>("filePath")
                    val fileName = call.argument<String>("fileName") ?: "download.bin"
                    val mimeType =
                        call.argument<String>("mimeType") ?: "application/octet-stream"
                    val relativePath =
                        call.argument<String>("relativePath") ?: "Download/GitHubBoost"
                    val saved = if (filePath == null) {
                        null
                    } else {
                        exportToDownloads(filePath, fileName, mimeType, relativePath)
                    }
                    result.success(saved)
                }
                "openContentUri" -> {
                    val uri = call.argument<String>("uri")
                    val mimeType =
                        call.argument<String>("mimeType") ?: "application/octet-stream"
                    result.success(
                        if (uri == null) false else openContentUri(uri, mimeType),
                    )
                }
                "shareContentUri" -> {
                    val uri = call.argument<String>("uri")
                    val mimeType =
                        call.argument<String>("mimeType") ?: "application/octet-stream"
                    val title = call.argument<String>("title") ?: "GitHub Boost"
                    result.success(
                        if (uri == null) false else shareContentUri(uri, mimeType, title),
                    )
                }
                "installApk" -> {
                    val uri = call.argument<String>("uri")
                    val path = call.argument<String>("path")
                    val fileName = call.argument<String>("fileName") ?: "package.apk"
                    result.success(installApk(uri, path, fileName))
                }
                "deleteSavedFile" -> {
                    val uri = call.argument<String>("uri")
                    val path = call.argument<String>("path")
                    result.success(deleteSavedFile(uri, path))
                }
                "updateNotification" -> {
                    DownloadService.update(
                        this,
                        call.argument<String>("title") ?: "下载",
                        call.argument<String>("text") ?: "",
                        call.argument<Int>("progress") ?: 0,
                        call.argument<Boolean>("paused") ?: false,
                    )
                    result.success(null)
                }
                "stopNotification" -> {
                    DownloadService.stop(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, LINK_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    val link = pendingLink
                    if (!link.isNullOrEmpty()) {
                        events?.success(link)
                        pendingLink = null
                    }
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            },
        )

        MethodChannel(messenger, DNS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "webViewProxySupported" -> result.success(webViewProxySupported())
                "start" -> {
                    try {
                        val server = dnsProxy ?: DnsProxyServer().also { dnsProxy = it }
                        result.success(server.start())
                    } catch (error: Exception) {
                        result.error("start_failed", error.message, null)
                    }
                }
                "stop" -> {
                    dnsProxy?.stop()
                    dnsProxy = null
                    result.success(null)
                }
                "setHosts" -> {
                    @Suppress("UNCHECKED_CAST")
                    val hosts =
                        call.argument<Map<String, List<String>>>("hosts") ?: emptyMap()
                    val server = dnsProxy ?: DnsProxyServer().also { dnsProxy = it }
                    server.updateHosts(hosts)
                    val proxyType = call.argument<String>("proxyType")
                    val proxyHost = call.argument<String>("proxyHost")
                    val proxyPort = call.argument<Int>("proxyPort") ?: 0
                    server.updateUpstream(
                        if ((proxyType == "http" || proxyType == "https") &&
                            !proxyHost.isNullOrEmpty() &&
                            proxyPort > 0
                        ) {
                            DnsProxyServer.UpstreamProxy(
                                proxyHost,
                                proxyPort,
                                call.argument<String>("proxyUsername"),
                                call.argument<String>("proxyPassword"),
                            )
                        } else {
                            null
                        },
                    )
                    result.success(null)
                }
                "applyWebViewProxy" -> {
                    val port = call.argument<Int>("port") ?: 0
                    applyWebViewProxy(port) { applied ->
                        runOnUiThread { result.success(applied) }
                    }
                }
                "clearWebViewProxy" -> clearWebViewProxy {
                    runOnUiThread { result.success(null) }
                }
                "status" -> result.success(
                    mapOf(
                        "supported" to webViewProxySupported(),
                        "running" to (dnsProxy != null),
                        "port" to (dnsProxy?.port ?: 0),
                    ),
                )
                else -> result.notImplemented()
            }
        }
    }

    /** WebView 是否支持应用级代理覆盖（PROXY_OVERRIDE）。 */
    private fun webViewProxySupported(): Boolean {
        return try {
            WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE)
        } catch (error: Throwable) {
            false
        }
    }

    /** 让应用内 WebView 走本机 DNS 代理。 */
    private fun applyWebViewProxy(port: Int, done: (Boolean) -> Unit) {
        if (port <= 0 || !webViewProxySupported()) {
            done(false)
            return
        }
        runOnUiThread {
            try {
                val config = ProxyConfig.Builder()
                    .addProxyRule("127.0.0.1:$port")
                    .addDirect()
                    .build()
                ProxyController.getInstance().setProxyOverride(
                    config,
                    Executor { runnable -> runnable.run() },
                ) { done(true) }
            } catch (error: Throwable) {
                Log.w(DNS_TAG, "setProxyOverride failed", error)
                done(false)
            }
        }
    }

    private fun clearWebViewProxy(done: () -> Unit) {
        if (!webViewProxySupported()) {
            done()
            return
        }
        runOnUiThread {
            try {
                ProxyController.getInstance().clearProxyOverride(
                    Executor { runnable -> runnable.run() },
                ) { done() }
            } catch (error: Throwable) {
                Log.w(DNS_TAG, "clearProxyOverride failed", error)
                done()
            }
        }
    }

    /** 打开系统文件夹选择器（SAF），结果在 onActivityResult 中回传。 */
    private fun launchTreePicker(result: MethodChannel.Result) {
        if (pendingPickResult != null) {
            result.error("busy", "已有目录选择正在进行", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
        }
        pendingPickResult = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_PICK_TREE)
        } catch (error: Exception) {
            pendingPickResult = null
            result.error("unsupported", error.message, null)
        }
    }

    @Deprecated("FlutterActivity 仍基于 android.app.Activity")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_PICK_TREE) return
        val result = pendingPickResult
        pendingPickResult = null
        val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri == null) {
            result?.success(null)
            return
        }
        try {
            contentResolver.takePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
        } catch (_: SecurityException) {
            // 少数文件管理器不授予持久权限，退化为一次性授权。
        }
        result?.success(
            mapOf("uri" to uri.toString(), "label" to treeLabel(uri)),
        )
    }

    private fun extractLink(intent: Intent?): String? {
        if (intent == null) return null
        if (intent.action == Intent.ACTION_SEND && intent.type?.startsWith("text/") == true) {
            val text = intent.getStringExtra(Intent.EXTRA_TEXT) ?: return null
            return URL_REGEX.find(text)?.value
        }
        return intent.dataString
    }

    /** 把 SAF docId（如 primary:Download/xxx）转换成可读路径。 */
    private fun treeLabel(uri: Uri): String {
        val docId = runCatching { DocumentsContract.getTreeDocumentId(uri) }.getOrNull()
            ?: return uri.lastPathSegment ?: "Downloads"
        val parts = docId.split(":", limit = 2)
        val path = parts.getOrNull(1)?.takeIf { it.isNotBlank() }
        return path ?: docId
    }

    private fun saveToTree(
        treeUri: String,
        filePath: String,
        fileName: String,
        mimeType: String,
    ): Map<String, String>? {
        return try {
            val source = File(filePath)
            if (!source.exists()) return null
            val tree = Uri.parse(treeUri)
            val docId = runCatching {
                DocumentsContract.getTreeDocumentId(tree)
            }.getOrNull() ?: return null
            val parent = DocumentsContract.buildDocumentUriUsingTree(tree, docId)
            val created = runCatching {
                DocumentsContract.createDocument(contentResolver, parent, mimeType, fileName)
            }.getOrNull() ?: return null
            val output = contentResolver.openOutputStream(created, "w") ?: return null
            output.use { stream ->
                source.inputStream().use { input -> input.copyTo(stream) }
            }
            mapOf(
                "uri" to created.toString(),
                "location" to "${treeLabel(tree)}/$fileName",
            )
        } catch (error: Exception) {
            null
        }
    }

    /**
     * 通过 MediaStore 写入系统下载目录；Android 9 及以下退回应用外部下载目录
     * （不需要额外存储权限，返回本地路径而非 content uri）。
     */
    private fun exportToDownloads(
        filePath: String,
        fileName: String,
        mimeType: String,
        relativePath: String,
    ): Map<String, String>? {
        return try {
            val source = File(filePath)
            if (!source.exists()) return null
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                    put(MediaStore.Downloads.MIME_TYPE, mimeType)
                    put(MediaStore.Downloads.RELATIVE_PATH, relativePath)
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                val resolver = contentResolver
                val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                    ?: return null
                resolver.openOutputStream(uri)?.use { output ->
                    source.inputStream().use { input -> input.copyTo(output) }
                } ?: return null
                values.clear()
                values.put(MediaStore.Downloads.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
                mapOf(
                    "uri" to uri.toString(),
                    "location" to "$relativePath/$fileName",
                )
            } else {
                val targetDir = File(
                    getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS),
                    relativePath.substringAfterLast('/'),
                )
                targetDir.mkdirs()
                val target = File(targetDir, fileName)
                source.copyTo(target, overwrite = true)
                mapOf(
                    "uri" to "",
                    "location" to target.absolutePath,
                )
            }
        } catch (error: Exception) {
            null
        }
    }

    private fun openContentUri(uri: String, mimeType: String): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(Uri.parse(uri), mimeType)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(Intent.createChooser(intent, null))
            true
        } catch (error: ActivityNotFoundException) {
            false
        }
    }

    private fun shareContentUri(uri: String, mimeType: String, title: String): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = mimeType
                putExtra(Intent.EXTRA_STREAM, Uri.parse(uri))
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(Intent.createChooser(intent, title))
            true
        } catch (error: ActivityNotFoundException) {
            false
        }
    }

    /**
     * 安装已下载的 APK。
     *
     * 安装器运行在独立进程，直接传递 MediaStore/SAF 的 content uri 在部分机型上会被
     * 读取失败，因此先复制到应用缓存再通过 FileProvider 授权。返回三种状态：
     * `started`（已拉起安装器）、`permission_requested`（已跳转授权页）、`failed`。
     */
    private fun installApk(uriString: String?, path: String?, fileName: String): String {
        val apkFile = try {
            stageApk(uriString, path, fileName)
        } catch (error: Exception) {
            null
        } ?: return "failed"

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !packageManager.canRequestPackageInstalls()
        ) {
            pendingInstall = apkFile
            val grantIntent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName"),
            )
            return try {
                startActivity(grantIntent)
                "permission_requested"
            } catch (error: Exception) {
                pendingInstall = null
                "failed"
            }
        }

        return if (startInstaller(apkFile)) "started" else "failed"
    }

    /** 把 content uri 或本地路径中的 APK 复制到 cache/apk 下，供 FileProvider 使用。 */
    private fun stageApk(uriString: String?, path: String?, fileName: String): File? {
        val input: InputStream? = when {
            !uriString.isNullOrEmpty() ->
                contentResolver.openInputStream(Uri.parse(uriString))
            !path.isNullOrEmpty() && File(path).exists() -> File(path).inputStream()
            else -> null
        }
        if (input == null) return null

        val dir = File(cacheDir, "apk").apply { mkdirs() }
        val safeName = fileName.substringAfterLast('/').ifBlank { "package.apk" }
        val target = File(dir, safeName)
        if (target.exists()) target.delete()
        input.use { stream ->
            target.outputStream().use { output -> stream.copyTo(output) }
        }
        return target
    }

    private fun startInstaller(apkFile: File): Boolean {
        return try {
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                apkFile,
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, APK_MIME_TYPE)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (error: Exception) {
            false
        }
    }

    /** 删除已落盘的文件：优先 content uri（MediaStore / SAF），否则退回本地路径。 */
    private fun deleteSavedFile(uriString: String?, path: String?): Boolean {
        var deleted = false
        if (!uriString.isNullOrEmpty()) {
            val uri = Uri.parse(uriString)
            deleted = runCatching {
                contentResolver.delete(uri, null, null) > 0
            }.getOrDefault(false)
            if (!deleted) {
                deleted = runCatching {
                    DocumentsContract.deleteDocument(contentResolver, uri)
                }.getOrDefault(false)
            }
        }
        if (!deleted && !path.isNullOrEmpty()) {
            deleted = runCatching { File(path).delete() }.getOrDefault(false)
        }
        return deleted
    }

    companion object {
        private const val CHANNEL = "com.xmper.github_boost_downloader/platform"
        private const val LINK_CHANNEL = "com.xmper.github_boost_downloader/links"
        private const val DNS_CHANNEL = "com.xmper.github_boost_downloader/dns"
        private const val DNS_TAG = "GbDnsProxy"
        private const val REQUEST_PICK_TREE = 4201
        private const val REQUEST_NOTIFICATIONS = 4202
        private const val PREFS_NAME = "gbd_prefs"
        private const val KEY_NOTIFICATION_REQUESTED = "notification_permission_requested"
        private const val APK_MIME_TYPE = "application/vnd.android.package-archive"
        private val URL_REGEX = Regex("https?://\\S+")

        /** 进程级 DNS 代理：Activity 重建时复用，避免 WebView 代理指向失效端口。 */
        @Volatile
        private var dnsProxy: DnsProxyServer? = null
    }
}
