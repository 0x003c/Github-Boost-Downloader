import 'dart:convert';
import 'dart:typed_data';

import 'raw_link.dart';

/// HTTP 响应头。
class HttpResponseHead {
  HttpResponseHead({
    required this.statusCode,
    required this.reasonPhrase,
    required this.headers,
    required this.httpVersion,
  });

  final int statusCode;
  final String reasonPhrase;
  final Map<String, String> headers;
  final String httpVersion;

  bool get isSuccess => statusCode >= 200 && statusCode < 300;
  bool get isRedirect =>
      statusCode == 301 ||
      statusCode == 302 ||
      statusCode == 303 ||
      statusCode == 307 ||
      statusCode == 308;

  String? operator [](String name) => headers[name.toLowerCase()];

  int? get contentLength {
    final String? value = headers['content-length'];
    if (value == null) return null;
    return int.tryParse(value.trim());
  }

  bool get isChunked {
    final String? value = headers['transfer-encoding'];
    return value != null && value.toLowerCase().contains('chunked');
  }

  bool get acceptsRanges {
    final String? value = headers['accept-ranges'];
    return value != null && value.toLowerCase().contains('bytes');
  }

  String? get etag => headers['etag'];
  String? get lastModified => headers['last-modified'];

  static HttpResponseHead parse(Uint8List raw) {
    final String text = latin1.decode(raw, allowInvalid: true);
    final List<String> lines = text.split('\r\n');
    if (lines.isEmpty || lines.first.trim().isEmpty) {
      throw NetworkException('响应头为空');
    }
    final List<String> statusLine = lines.first.trim().split(RegExp(r'\s+'));
    if (statusLine.length < 2) {
      throw NetworkException('非法状态行: ${lines.first}');
    }
    final int code = int.tryParse(statusLine[1]) ?? 0;
    final String reason = statusLine.length > 2
        ? statusLine.sublist(2).join(' ')
        : '';

    final Map<String, String> headers = <String, String>{};
    for (int i = 1; i < lines.length; i++) {
      final String line = lines[i];
      if (line.isEmpty) continue;
      final int index = line.indexOf(':');
      if (index <= 0) continue;
      final String key = line.substring(0, index).trim().toLowerCase();
      final String value = line.substring(index + 1).trim();
      final String? existing = headers[key];
      headers[key] = existing == null ? value : '$existing, $value';
    }

    return HttpResponseHead(
      statusCode: code,
      reasonPhrase: reason,
      headers: headers,
      httpVersion: statusLine.first,
    );
  }

  @override
  String toString() => '$httpVersion $statusCode $reasonPhrase';
}

/// 依次产出响应体字节：自动处理 content-length / chunked / 连接关闭三种情况。
class HttpBodyReader {
  HttpBodyReader(this.head, this._link, {this.timeout = const Duration(seconds: 30)});

  final HttpResponseHead head;
  final RawLink _link;
  final Duration timeout;

  int _remaining = -1;
  bool _done = false;
  int _chunkRemaining = 0;

  int get consumedBytes => _consumed;
  int _consumed = 0;

  Future<Uint8List?> next() async {
    if (_done) return null;
    if (head.isChunked) return _nextChunked();

    if (head.contentLength != null) {
      if (_remaining < 0) _remaining = head.contentLength!;
      if (_remaining <= 0) {
        _done = true;
        return null;
      }
      final Uint8List? chunk = await _link.readUpTo(
        _remaining,
        timeout: timeout,
      );
      if (chunk == null) {
        _done = true;
        return null;
      }
      _remaining -= chunk.length;
      _consumed += chunk.length;
      return chunk;
    }

    final Uint8List? chunk = await _link.readSome(timeout: timeout);
    if (chunk == null) {
      _done = true;
      return null;
    }
    _consumed += chunk.length;
    return chunk;
  }

  Future<Uint8List?> _nextChunked() async {
    if (_chunkRemaining == 0) {
      final String sizeLine = await _readLine();
      final String trimmed = sizeLine.split(';').first.trim();
      if (trimmed.isEmpty) return _nextChunked();
      final int size = int.tryParse(trimmed, radix: 16) ?? 0;
      if (size == 0) {
        // 读取 trailer 直到空行
        while (true) {
          final String line = await _readLine();
          if (line.isEmpty) break;
        }
        _done = true;
        return null;
      }
      _chunkRemaining = size;
    }

    final Uint8List? chunk = await _link.readUpTo(
      _chunkRemaining,
      timeout: timeout,
    );
    if (chunk == null) {
      _done = true;
      return null;
    }
    _chunkRemaining -= chunk.length;
    _consumed += chunk.length;
    if (_chunkRemaining == 0) {
      await _readLine(); // 块尾 CRLF
    }
    return chunk;
  }

  Future<String> _readLine() async {
    final Uint8List raw = await _link.readUntil(
      const <int>[13, 10],
      timeout: timeout,
      maxBytes: 8192,
    );
    return latin1.decode(raw.sublist(0, raw.length - 2), allowInvalid: true);
  }

  /// 读取剩余全部内容（有上限，避免内存爆掉）。
  Future<Uint8List> readAll({int maxBytes = 8 * 1024 * 1024}) async {
    final BytesBuilder builder = BytesBuilder(copy: false);
    while (true) {
      final Uint8List? chunk = await next();
      if (chunk == null) break;
      builder.add(chunk);
      if (builder.length > maxBytes) {
        throw NetworkException('响应体超过 $maxBytes 字节上限');
      }
    }
    return builder.takeBytes();
  }

  String? decodeAsText(Uint8List bytes) {
    final String? charset = _charset;
    try {
      if (charset != null && charset.toLowerCase() != 'utf-8') {
        return const Utf8Decoder(allowMalformed: true).convert(bytes);
      }
      return utf8.decode(bytes, allowMalformed: true);
    } catch (_) {
      return null;
    }
  }

  String? get _charset {
    final String? contentType = head['content-type'];
    if (contentType == null) return null;
    final RegExpMatch? match = RegExp(
      r'charset=([\w-]+)',
      caseSensitive: false,
    ).firstMatch(contentType);
    return match?.group(1);
  }
}
