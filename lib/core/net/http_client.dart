import 'dart:async';
import 'dart:typed_data';

import '../utils/logger.dart';
import 'http_response.dart';
import 'proxy_config.dart';
import 'raw_link.dart';

/// 一次 HTTP 请求的结果：状态头 + 可增量读取的响应体 + 中断句柄。
class HttpAttempt {
  HttpAttempt({
    required this.head,
    required this.body,
    required this.uri,
    required RawLink link,
  }) : _link = link;

  final HttpResponseHead head;
  final HttpBodyReader body;
  final Uri uri;
  final RawLink _link;
  bool _aborted = false;

  bool get isSuccess => head.isSuccess;

  /// 读取剩余响应体并释放连接。
  Future<Uint8List> readAll({int maxBytes = 8 * 1024 * 1024}) async {
    try {
      return await body.readAll(maxBytes: maxBytes);
    } finally {
      abort();
    }
  }

  Future<String> readText({int maxBytes = 8 * 1024 * 1024}) async {
    final Uint8List bytes = await readAll(maxBytes: maxBytes);
    return body.decodeAsText(bytes) ?? '';
  }

  Future<void> drain() async {
    try {
      while (await body.next() != null) {
        // 丢弃
      }
    } catch (_) {
      // 忽略读取尾部错误
    } finally {
      abort();
    }
  }

  void abort() {
    if (_aborted) return;
    _aborted = true;
    _link.destroy();
  }

  void closeGracefully() => _link.closeGracefully();
}

/// 自研 HTTP/1.1 客户端，保证代理语义（直连 / HTTP / HTTPS / SOCKS5）在
/// 探测、API 与下载之间完全一致。
class BoostHttpClient {
  BoostHttpClient({
    this.proxy = const ProxyConfig(),
    this.timeout = const Duration(seconds: 15),
    this.userAgent = defaultUserAgent,
    this.maxRedirects = 5,
  });

  static const String defaultUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) GitHubBoostDownloader/1.0';

  final ProxyConfig proxy;
  final Duration timeout;
  final String userAgent;
  final int maxRedirects;

  Future<HttpAttempt> send(
    Uri uri, {
    String method = 'GET',
    Map<String, String>? headers,
    bool followRedirects = true,
  }) async {
    Uri current = uri;
    for (int redirect = 0; redirect <= maxRedirects; redirect++) {
      final HttpAttempt attempt = await _open(current, method, headers);
      if (followRedirects &&
          attempt.head.isRedirect &&
          attempt.head['location'] != null) {
        final String location = attempt.head['location']!;
        attempt.abort();
        current = current.resolve(location);
        log.debug('重定向 -> $current');
        continue;
      }
      return attempt;
    }
    throw NetworkException('重定向次数超过 $maxRedirects 次');
  }

  Future<HttpAttempt> _open(
    Uri uri,
    String method,
    Map<String, String>? headers,
  ) async {
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      throw NetworkException('不支持的协议: ${uri.scheme}');
    }
    final bool secure = uri.scheme == 'https';
    final int port = uri.hasPort ? uri.port : (secure ? 443 : 80);

    final RawLink link = await RawLink.connect(
      host: uri.host,
      port: port,
      secure: secure,
      proxy: proxy,
      timeout: timeout,
    );

    try {
      final bool absoluteForm =
          !secure && proxy.enabled && proxy.type != ProxyType.socks5;
      final String path = uri.path.isEmpty ? '/' : uri.path;
      final String target = absoluteForm
          ? uri.replace(fragment: '').toString()
          : (uri.hasQuery ? '$path?${uri.query}' : path);

      final String hostHeader = uri.hasPort && uri.port != (secure ? 443 : 80)
          ? '${uri.host}:${uri.port}'
          : uri.host;

      final StringBuffer request = StringBuffer()
        ..write('$method $target HTTP/1.1\r\n')
        ..write('Host: $hostHeader\r\n')
        ..write('User-Agent: $userAgent\r\n')
        ..write('Accept: */*\r\n')
        ..write('Accept-Encoding: identity\r\n')
        ..write('Connection: close\r\n');

      final String? proxyAuth = absoluteForm ? proxy.basicAuthHeader : null;
      if (proxyAuth != null) {
        request.write('Proxy-Authorization: $proxyAuth\r\n');
      }
      if (headers != null) {
        for (final MapEntry<String, String> entry in headers.entries) {
          request.write('${entry.key}: ${entry.value}\r\n');
        }
      }
      request.write('\r\n');

      await link.writeAll(request.toString());

      final Uint8List rawHead = await link.readUntil(
        const <int>[13, 10, 13, 10],
        timeout: timeout,
        maxBytes: 65536,
      );
      final HttpResponseHead head = HttpResponseHead.parse(
        Uint8List.fromList(rawHead.sublist(0, rawHead.length - 4)),
      );

      log.debug('$method $uri -> ${head.statusCode} ${head.reasonPhrase}');

      return HttpAttempt(
        head: head,
        body: HttpBodyReader(head, link, timeout: timeout),
        uri: uri,
        link: link,
      );
    } catch (error) {
      link.destroy();
      if (error is NetworkException) rethrow;
      throw NetworkException('请求失败: $error', retryable: true);
    }
  }

  /// 便捷 GET，自动读取全部响应体并关闭连接。
  Future<({HttpResponseHead head, Uint8List bytes})> getBytes(
    Uri uri, {
    Map<String, String>? headers,
    int maxBytes = 8 * 1024 * 1024,
  }) async {
    final HttpAttempt attempt = await send(uri, headers: headers);
    final Uint8List bytes = await attempt.readAll(maxBytes: maxBytes);
    return (head: attempt.head, bytes: bytes);
  }

  /// 仅探测响应头（使用 Range 只取极少数据），返回状态与耗时。
  Future<({HttpResponseHead head, int latencyMs})> probe(
    Uri uri, {
    Duration? timeoutOverride,
    String range = 'bytes=0-1023',
  }) async {
    final Stopwatch stopwatch = Stopwatch()..start();
    final BoostHttpClient client = timeoutOverride == null
        ? this
        : BoostHttpClient(
            proxy: proxy,
            timeout: timeoutOverride,
            userAgent: userAgent,
          );
    final HttpAttempt attempt = await client.send(
      uri,
      headers: <String, String>{'Range': range},
    );
    stopwatch.stop();
    attempt.abort();
    return (head: attempt.head, latencyMs: stopwatch.elapsedMilliseconds);
  }
}
