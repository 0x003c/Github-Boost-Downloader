package com.xmper.github_boost_downloader

import android.util.Base64
import android.util.Log
import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.io.OutputStream
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import java.net.URI
import java.util.LinkedHashSet
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * 本机 HTTP 代理：把内置 WebView 的流量转到优选 IP 上。
 *
 * - 只监听 127.0.0.1，随机端口，无需认证；
 * - HTTPS 走 CONNECT 隧道透传，TLS/SNI 与证书校验仍由 WebView 内核完成；
 * - 命中「域名 -> 优选 IP」映射时先连优选 IP，失败后回退系统 DNS；
 * - 其余域名直接按系统解析结果连接，不影响正常浏览。
 */
class DnsProxyServer {
    private val tag = "GbDnsProxy"
    private val running = AtomicBoolean(false)
    private var pool = Executors.newCachedThreadPool()
    private var server: ServerSocket? = null

    @Volatile
    private var portValue = 0

    @Volatile
    private var hostIps: Map<String, List<String>> = emptyMap()

    /** 近期连接失败的地址，短时间内跳过，避免每次请求都白等超时。 */
    private val failedUntil = ConcurrentHashMap<String, Long>()

    /** 应用内已有的 HTTP/HTTPS 代理通道，优选 IP 不可用时叠加使用。 */
    data class UpstreamProxy(
        val host: String,
        val port: Int,
        val username: String? = null,
        val password: String? = null,
    )

    @Volatile
    private var upstream: UpstreamProxy? = null

    val port: Int get() = portValue

    fun updateHosts(value: Map<String, List<String>>) {
        hostIps = value.mapValues { entry -> entry.value.take(4) }
    }

    fun updateUpstream(value: UpstreamProxy?) {
        upstream = value
    }

    fun start(): Int {
        if (running.get()) return portValue
        failedUntil.clear()
        pool = Executors.newCachedThreadPool()
        val socket = ServerSocket(0, 64, InetAddress.getByName("127.0.0.1"))
        server = socket
        portValue = socket.localPort
        running.set(true)
        pool.execute { acceptLoop(socket) }
        Log.i(tag, "listening on 127.0.0.1:$portValue")
        return portValue
    }

    fun stop() {
        running.set(false)
        runCatching { server?.close() }
        server = null
        portValue = 0
        runCatching { pool.shutdownNow() }
    }

    private fun acceptLoop(socket: ServerSocket) {
        while (running.get() && !socket.isClosed) {
            val client = try {
                socket.accept()
            } catch (error: Exception) {
                break
            }
            pool.execute {
                try {
                    handle(client)
                } catch (error: Exception) {
                    Log.d(tag, "handle error: ${error.message}")
                } finally {
                    runCatching { client.close() }
                }
            }
        }
    }

    private fun handle(client: Socket) {
        client.soTimeout = HEAD_TIMEOUT_MS
        val input = BufferedInputStream(client.getInputStream())
        val head = readHead(input) ?: return
        val lines = head.split("\r\n")
        if (lines.isEmpty()) return
        val parts = lines[0].split(" ")
        if (parts.size < 3) return
        val method = parts[0]
        val target = parts[1]
        if (method.equals("CONNECT", ignoreCase = true)) {
            handleConnect(client, input, target)
        } else {
            handleHttp(client, input, method, target, lines)
        }
    }

    /** HTTPS：连上优选 IP 后回 200，之后原样透传（WebView 自己完成 TLS）。 */
    private fun handleConnect(client: Socket, input: InputStream, target: String) {
        val hostPort = splitHostPort(target, 443)
        if (hostPort == null) {
            reply(client, 400)
            return
        }
        val upstream = connectUpstream(hostPort.first, hostPort.second)
        if (upstream == null) {
            reply(client, 502)
            return
        }
        try {
            val clientOut = client.getOutputStream()
            clientOut.write("HTTP/1.1 200 Connection Established\r\n\r\n".toByteArray())
            clientOut.flush()
            client.soTimeout = IDLE_TIMEOUT_MS
            upstream.soTimeout = IDLE_TIMEOUT_MS
            pipe(input, upstream.getOutputStream(), upstream.getInputStream(), clientOut)
        } finally {
            runCatching { upstream.close() }
        }
    }

    /** 普通 HTTP：重写请求行为 origin-form 后转发，响应原样回传。 */
    private fun handleHttp(
        client: Socket,
        input: InputStream,
        method: String,
        target: String,
        lines: List<String>,
    ) {
        val uri = try {
            URI(target)
        } catch (error: Exception) {
            null
        }
        val host = uri?.host
        if (uri == null || host.isNullOrEmpty()) {
            reply(client, 400)
            return
        }
        val port = if (uri.port > 0) uri.port else 80
        val upstream = connectUpstream(host, port)
        if (upstream == null) {
            reply(client, 502)
            return
        }
        try {
            upstream.soTimeout = IDLE_TIMEOUT_MS
            client.soTimeout = IDLE_TIMEOUT_MS
            val path = (uri.rawPath?.takeIf { it.isNotEmpty() } ?: "/") +
                (uri.rawQuery?.let { "?$it" } ?: "")
            val builder = StringBuilder()
            builder.append(method).append(' ').append(path).append(" HTTP/1.1\r\n")
            for (line in lines.drop(1)) {
                if (line.isEmpty()) continue
                val name = line.substringBefore(':').trim().lowercase()
                if (name == "proxy-connection" || name == "proxy-authorization") continue
                builder.append(line).append("\r\n")
            }
            builder.append("\r\n")
            val upstreamOut = upstream.getOutputStream()
            upstreamOut.write(builder.toString().toByteArray())
            upstreamOut.flush()
            pipe(input, upstreamOut, upstream.getInputStream(), client.getOutputStream())
        } finally {
            runCatching { upstream.close() }
        }
    }

    /** 先试优选 IP，全部失败后回退系统 DNS。 */
    private fun connectUpstream(host: String, port: Int): Socket? {
        val preferred = hostIps[host.lowercase()].orEmpty()
        for (ip in preferred.take(4)) {
            connectIp(ip, port, PREFERRED_CONNECT_TIMEOUT_MS)?.let { socket ->
                Log.d(tag, "connect $host:$port via preferred $ip")
                return socket
            }
        }
        // 叠加已有的代理通道：优选 IP 不可用时交给上游代理。
        connectViaUpstream(host, port)?.let { socket ->
            Log.d(tag, "connect $host:$port via upstream proxy")
            return socket
        }
        val resolved = try {
            InetAddress.getAllByName(host).mapNotNull { it.hostAddress }
        } catch (error: Exception) {
            Log.d(tag, "system dns failed for $host: ${error.message}")
            emptyList()
        }
        // 非优选域名多数与本应用无关，快速失败即可，避免拖慢页面加载。
        for (ip in LinkedHashSet(resolved).take(2)) {
            connectIp(ip, port, FALLBACK_CONNECT_TIMEOUT_MS)?.let { return it }
        }
        Log.d(tag, "connect $host:$port failed")
        return null
    }

    /** 通过应用内已配置的 HTTP/HTTPS 代理建立 CONNECT 隧道。 */
    private fun connectViaUpstream(host: String, port: Int): Socket? {
        val proxy = upstream ?: return null
        return try {
            val socket = Socket()
            socket.connect(
                InetSocketAddress(proxy.host, proxy.port),
                PREFERRED_CONNECT_TIMEOUT_MS,
            )
            socket.soTimeout = HEAD_TIMEOUT_MS
            val builder = StringBuilder()
            builder.append("CONNECT ").append(host).append(':').append(port)
                .append(" HTTP/1.1\r\n")
            builder.append("Host: ").append(host).append(':').append(port).append("\r\n")
            val user = proxy.username
            if (!user.isNullOrEmpty()) {
                val credentials = "$user:${proxy.password ?: ""}"
                val encoded = Base64.encodeToString(credentials.toByteArray(), Base64.NO_WRAP)
                builder.append("Proxy-Authorization: Basic ").append(encoded).append("\r\n")
            }
            builder.append("\r\n")
            val out = socket.getOutputStream()
            out.write(builder.toString().toByteArray())
            out.flush()
            val head = readHead(socket.getInputStream())
            if (head == null || !head.contains(" 200")) {
                Log.d(tag, "upstream rejected $host:$port")
                runCatching { socket.close() }
                return null
            }
            socket.soTimeout = 0
            socket
        } catch (error: Exception) {
            Log.d(tag, "upstream connect $host:$port failed: ${error.message}")
            null
        }
    }

    private fun connectIp(ip: String, port: Int, timeoutMs: Int): Socket? {
        val key = "$ip:$port"
        val blockedUntil = failedUntil[key] ?: 0L
        if (blockedUntil > System.currentTimeMillis()) {
            Log.d(tag, "skip $key (recent failure)")
            return null
        }
        return try {
            val socket = Socket()
            socket.connect(InetSocketAddress(ip, port), timeoutMs)
            socket.soTimeout = 0
            failedUntil.remove(key)
            socket
        } catch (error: Exception) {
            Log.d(tag, "ip $key unreachable: ${error.message}")
            failedUntil[key] = System.currentTimeMillis() + FAILED_BACKOFF_MS
            null
        }
    }

    private fun pipe(
        clientIn: InputStream,
        upstreamOut: OutputStream,
        upstreamIn: InputStream,
        clientOut: OutputStream,
    ) {
        val upload = Thread { copyStream(clientIn, upstreamOut) }.apply {
            isDaemon = true
            name = "dns-proxy-up"
        }
        val download = Thread { copyStream(upstreamIn, clientOut) }.apply {
            isDaemon = true
            name = "dns-proxy-down"
        }
        upload.start()
        download.start()
        upload.join()
        download.join()
    }

    private fun copyStream(input: InputStream, output: OutputStream) {
        val buffer = ByteArray(16 * 1024)
        try {
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                if (read == 0) continue
                output.write(buffer, 0, read)
                output.flush()
            }
        } catch (error: Exception) {
            // 对端关闭或读超时
        } finally {
            runCatching { output.flush() }
        }
    }

    private fun readHead(input: InputStream): String? {
        val buffer = ByteArrayOutputStream()
        var matched = 0
        while (buffer.size() < MAX_HEAD_BYTES) {
            val byte = input.read()
            if (byte < 0) return null
            buffer.write(byte)
            matched = when {
                matched == 0 && byte == CR -> 1
                matched == 1 && byte == LF -> 2
                matched == 2 && byte == CR -> 3
                matched == 3 && byte == LF -> 4
                byte == CR -> 1
                else -> 0
            }
            if (matched == 4) {
                return buffer.toString("ISO-8859-1").dropLast(4)
            }
        }
        return null
    }

    private fun splitHostPort(target: String, defaultPort: Int): Pair<String, Int>? {
        val index = target.lastIndexOf(':')
        if (index <= 0) return null
        val host = target.substring(0, index).trim('[', ']')
        if (host.isEmpty()) return null
        val port = target.substring(index + 1).toIntOrNull() ?: defaultPort
        return host to port
    }

    private fun reply(client: Socket, code: Int) {
        val reason = if (code == 502) "Bad Gateway" else "Bad Request"
        runCatching {
            client.getOutputStream().write(
                "HTTP/1.1 $code $reason\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
                    .toByteArray(),
            )
        }
    }

    companion object {
        private const val CR = 13
        private const val LF = 10
        private const val MAX_HEAD_BYTES = 64 * 1024
        private const val PREFERRED_CONNECT_TIMEOUT_MS = 3500
        private const val FALLBACK_CONNECT_TIMEOUT_MS = 2000
        private const val HEAD_TIMEOUT_MS = 15000
        private const val IDLE_TIMEOUT_MS = 60000
        private const val FAILED_BACKOFF_MS = 5 * 60 * 1000L
    }
}
