import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/core/net/http_response.dart';

void main() {
  group('HttpResponseHead.parse', () {
    test('parses status line and headers', () {
      final Uint8List raw = Uint8List.fromList(
        utf8.encode(
          'HTTP/1.1 206 Partial Content\r\n'
          'Content-Length: 1024\r\n'
          'Content-Range: bytes 0-0/4096\r\n'
          'ETag: "abc"\r\n'
          '\r\n',
        ),
      );
      final HttpResponseHead head = HttpResponseHead.parse(raw);
      expect(head.statusCode, 206);
      expect(head.reasonPhrase, 'Partial Content');
      expect(head.contentLength, 1024);
      expect(head.etag, '"abc"');
      expect(head.isSuccess, isTrue);
      expect(head.isRedirect, isFalse);
      expect(head.acceptsRanges, isFalse);
    });

    test('detects chunked and redirects', () {
      final HttpResponseHead head = HttpResponseHead.parse(
        Uint8List.fromList(
          utf8.encode(
            'HTTP/1.1 302 Found\r\n'
            'Location: https://example.com/a\r\n'
            'Transfer-Encoding: chunked\r\n'
            '\r\n',
          ),
        ),
      );
      expect(head.isRedirect, isTrue);
      expect(head.isChunked, isTrue);
      expect(head['location'], 'https://example.com/a');
    });

    test('accept-ranges is detected', () {
      final HttpResponseHead head = HttpResponseHead.parse(
        Uint8List.fromList(
          utf8.encode(
            'HTTP/1.1 200 OK\r\nAccept-Ranges: bytes\r\n\r\n',
          ),
        ),
      );
      expect(head.acceptsRanges, isTrue);
    });

    test('invalid status line throws', () {
      expect(
        () => HttpResponseHead.parse(Uint8List.fromList(utf8.encode('\r\n'))),
        throwsA(isA<Exception>()),
      );
    });
  });
}
