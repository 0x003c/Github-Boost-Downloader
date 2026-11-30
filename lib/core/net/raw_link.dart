import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../utils/logger.dart';
import 'proxy_config.dart';
import 'socks5.dart';

/// 统一的网络异常，便于上层区分“可重试”和“不可重试”。
class NetworkException implements Exception {
  NetworkException(this.message, {this.statusCode, this.retryable = false});

  final String message;
  final int? statusCode;
  final bool retryable;

  @override
  String toString() =>
      'NetworkException($message${statusCode == null ? '' : ', status=$statusCode'})';
}

/// 基于 [RawSocket] 的底层链路：支持直连、HTTP 代理绝对 URI、CONNECT 隧道、
/// SOCKS5 以及握手完成后的 TLS 升级。
///
/// 之所以不用 `Socket`（Stream<Uint8List>），是因为套接字一旦被 `listen`，
/// 就无法再用 `SecureSocket.secure` 升级为 TLS；[RawSocket] 暴露的是事件流，
/// 可以在同一订阅上完成 TLS 升级。
class RawLink {
  RawLink._(this._socket, this._eventStream, this._readFn, {required this.tls}) {
    _socket.readEventsEnabled = true;
    _subscription = _eventStream.listen(
      _onEvent,
      onError: _onError,
      onDone: _onDone,
      cancelOnError: false,
    );
  }

  final RawSocket _socket;
  final Stream<RawSocketEvent> _eventStream;
  final Uint8List? Function() _readFn;
  final bool tls;

  StreamSubscription<RawSocketEvent>? _subscription;
  final List<int> _buffer = <int>[];
  Completer<void>? _waiter;
  bool _closed = false;
  bool _disposed = false;
  Object? _error;

  bool get isClosed => _closed && _buffer.isEmpty;
  int get bufferedBytes => _buffer.length;

  static Future<RawLink> connect({
    required String host,
    required int port,
    required bool secure,
    required ProxyConfig proxy,
    required Duration timeout,
  }) async {
    if (!proxy.enabled) {
      if (secure) {
        final RawSecureSocket socket = await RawSecureSocket.connect(
          host,
          port,
          timeout: timeout,
        ).timeout(timeout);
        return RawLink._(socket, socket, socket.read, tls: true);
      }
      final RawSocket socket = await RawSocket.connect(
        host,
        port,
        timeout: timeout,
      ).timeout(timeout);
      return RawLink._(socket, socket, socket.read, tls: false);
    }

    final RawSocket socket = await RawSocket.connect(
      proxy.host,
      proxy.port,
      timeout: timeout,
    ).timeout(timeout);
    RawLink link = RawLink._(socket, socket, socket.read, tls: false);
    try {
      if (proxy.type == ProxyType.socks5) {
        await Socks5Client.negotiate(
          link,
          host: host,
          port: port,
          username: proxy.username,
          password: proxy.password,
          timeout: timeout,
        );
      } else {
        await _httpConnect(link, host, port, proxy, timeout);
      }
      if (secure) {
        link = await link._upgradeTls(host, timeout);
      }
      return link;
    } catch (error) {
      link.destroy();
      rethrow;
    }
  }

  /// CONNECT 隧道，用于 HTTPS over HTTP 代理。
  static Future<void> _httpConnect(
    RawLink link,
    String host,
    int port,
    ProxyConfig proxy,
    Duration timeout,
  ) async {
    final StringBuffer buffer = StringBuffer()
      ..write('CONNECT $host:$port HTTP/1.1\r\n')
      ..write('Host: $host:$port\r\n')
      ..write('Proxy-Connection: keep-alive\r\n');
    final String? auth = proxy.basicAuthHeader;
    if (auth != null) {
      buffer.write('Proxy-Authorization: $auth\r\n');
    }
    buffer.write('\r\n');
    await link.writeAll(buffer.toString());

    final Uint8List head = await link.readUntil(
      const <int>[13, 10, 13, 10],
      timeout: timeout,
      maxBytes: 16384,
    );
    final String text = String.fromCharCodes(
      head.sublist(0, head.length - 4),
    );
    final List<String> lines = text.split('\r\n');
    final List<String> status = lines.first.split(' ');
    final int? code = status.length > 1 ? int.tryParse(status[1]) : null;
    if (code != 200) {
      throw NetworkException(
        '代理 CONNECT 失败: ${status.length > 1 ? status[1] : 'unknown'}',
        statusCode: code,
        retryable: code == null || code >= 500,
      );
    }
  }

  Future<RawLink> _upgradeTls(String host, Duration timeout) async {
    final StreamSubscription<RawSocketEvent>? subscription = _subscription;
    if (subscription == null) {
      throw NetworkException('TLS 升级失败：订阅已被释放');
    }
    final RawSecureSocket secured = await RawSecureSocket.secure(
      _socket,
      subscription: subscription,
      host: host,
    ).timeout(timeout);
    // secure() 接管了原订阅，旧 link 不能再操作套接字。
    _subscription = null;
    _disposed = true;
    return RawLink._(secured, secured, secured.read, tls: true);
  }

  void _onEvent(RawSocketEvent event) {
    if (_disposed) return;
    if (event == RawSocketEvent.read) {
      final Uint8List? data = _readFn();
      if (data != null && data.isNotEmpty) {
        _buffer.addAll(data);
      }
      _wake();
    } else if (event == RawSocketEvent.readClosed ||
        event == RawSocketEvent.closed) {
      _closed = true;
      _wake();
    }
  }

  void _onError(Object error, StackTrace stackTrace) {
    _error = error;
    _wake();
  }

  void _onDone() {
    _closed = true;
    _wake();
  }

  void _wake() {
    final Completer<void>? waiter = _waiter;
    if (waiter != null && !waiter.isCompleted) {
      waiter.complete();
    }
    _waiter = null;
  }

  Future<void> _waitForData(Duration timeout) async {
    if (_buffer.isNotEmpty || _closed) return;
    if (_error != null) {
      throw NetworkException('连接读取失败: $_error', retryable: true);
    }
    final Completer<void> completer = Completer<void>();
    _waiter = completer;
    await completer.future.timeout(
      timeout,
      onTimeout: () {
        if (identical(_waiter, completer)) _waiter = null;
        throw NetworkException('读取超时', retryable: true);
      },
    );
    if (_error != null) {
      throw NetworkException('连接读取失败: $_error', retryable: true);
    }
  }

  Future<void> writeAll(String text) async {
    if (_disposed) throw NetworkException('连接已关闭');
    final List<int> bytes = text.codeUnits;
    await writeBytes(bytes);
  }

  Future<void> writeBytes(List<int> bytes) async {
    if (_disposed) throw NetworkException('连接已关闭');
    int offset = 0;
    int guard = 0;
    while (offset < bytes.length) {
      final int written = _socket.write(bytes.sublist(offset));
      if (written <= 0) {
        guard++;
        if (guard > 200) {
          throw NetworkException('写入失败', retryable: true);
        }
        await Future<void>.delayed(const Duration(milliseconds: 5));
        continue;
      }
      offset += written;
    }
  }

  /// 读取最多 [maxBytes] 字节，数据不足时等待；返回 null 表示对端已关闭。
  Future<Uint8List?> readSome({
    Duration timeout = const Duration(seconds: 20),
    int maxBytes = 65536,
  }) async {
    if (_buffer.isEmpty) {
      await _waitForData(timeout);
    }
    if (_buffer.isEmpty) return null;
    final int take = _buffer.length > maxBytes ? maxBytes : _buffer.length;
    final Uint8List result = Uint8List.fromList(_buffer.sublist(0, take));
    _buffer.removeRange(0, take);
    return result;
  }

  /// 读取至多 [limit] 字节，但不保证读满。
  Future<Uint8List?> readUpTo(
    int limit, {
    Duration timeout = const Duration(seconds: 20),
  }) {
    return readSome(timeout: timeout, maxBytes: limit);
  }

  /// 读满 [count] 字节。
  Future<Uint8List> readExact(
    int count, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final BytesBuilder builder = BytesBuilder(copy: false);
    while (builder.length < count) {
      final Uint8List? chunk = await readSome(
        timeout: timeout,
        maxBytes: count - builder.length,
      );
      if (chunk == null) {
        throw NetworkException(
          '连接提前关闭：期望 $count 字节，实际 ${builder.length} 字节',
          retryable: true,
        );
      }
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  /// 读取到分隔符（包含分隔符）。
  Future<Uint8List> readUntil(
    List<int> delimiter, {
    Duration timeout = const Duration(seconds: 20),
    int maxBytes = 65536,
  }) async {
    final BytesBuilder builder = BytesBuilder(copy: false);
    while (true) {
      final int index = _indexOf(builder.toBytes(), delimiter);
      if (index >= 0) {
        // 多读到的部分要放回缓冲，避免丢失。
        final Uint8List all = builder.takeBytes();
        final int end = index + delimiter.length;
        if (end < all.length) {
          _buffer.insertAll(0, all.sublist(end));
        }
        return Uint8List.fromList(all.sublist(0, end));
      }
      if (builder.length > maxBytes) {
        throw NetworkException('响应头过大', retryable: false);
      }
      final Uint8List? chunk = await readSome(
        timeout: timeout,
        maxBytes: maxBytes - builder.length,
      );
      if (chunk == null) {
        throw NetworkException('连接提前关闭', retryable: true);
      }
      builder.add(chunk);
    }
  }

  static int _indexOf(Uint8List data, List<int> pattern) {
    if (pattern.isEmpty || data.length < pattern.length) return -1;
    final int first = pattern.first;
    for (int i = 0; i <= data.length - pattern.length; i++) {
      if (data[i] != first) continue;
      bool matched = true;
      for (int j = 1; j < pattern.length; j++) {
        if (data[i + j] != pattern[j]) {
          matched = false;
          break;
        }
      }
      if (matched) return i;
    }
    return -1;
  }

  void destroy() {
    if (_disposed) return;
    _disposed = true;
    try {
      _subscription?.cancel();
    } catch (_) {
      // 忽略
    }
    _subscription = null;
    try {
      _socket.close();
    } catch (_) {
      // 忽略
    }
    _wake();
  }

  void closeGracefully() {
    if (_disposed) return;
    try {
      _socket.close();
    } catch (_) {
      // 忽略
    }
  }
}

/// 便捷方法：打印链路建立结果（脱敏）。
void logLinkEstablished(String host, bool tls, ProxyConfig proxy) {
  log.debug('连接建立 ${tls ? 'https' : 'http'}://$host via $proxy');
}
