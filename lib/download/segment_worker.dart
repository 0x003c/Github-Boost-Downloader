import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import '../core/net/http_client.dart';
import '../core/net/proxy_config.dart';
import '../core/net/raw_link.dart';

class _Aborted implements Exception {
  const _Aborted();
}

/// 单个分段的下载 Isolate 入口。
///
/// 协议：
/// - 启动后先向 replyPort 发送 `{type: ready, port: <命令端口>}`
/// - 周期性发送 `{type: progress, index, downloaded}`
/// - 结束时发送 `{type: done|error, index, message?}`
/// - 父 isolate 通过命令端口发送 `'abort'` 协作取消
Future<void> segmentWorkerMain(Map<String, dynamic> args) async {
  final SendPort replyPort = args['replyPort'] as SendPort;
  final ReceivePort commandPort = ReceivePort();
  replyPort.send(<String, dynamic>{
    'type': 'ready',
    'port': commandPort.sendPort,
  });

  bool aborted = false;
  final StreamSubscription<dynamic> subscription = commandPort.listen((
    dynamic message,
  ) {
    if (message == 'abort') aborted = true;
  });

  final int index = (args['index'] as num).toInt();
  final String url = args['url'] as String;
  final String partPath = args['partPath'] as String;
  final int start = (args['start'] as num).toInt();
  final int end = (args['end'] as num).toInt();
  final int timeoutSeconds = (args['timeoutSeconds'] as num).toInt();
  final int maxRetries = (args['maxRetries'] as num).toInt();
  final int speedLimitKbps = (args['speedLimitKbps'] as num).toInt();
  final Map<String, dynamic> proxyJson =
      (args['proxy'] as Map).cast<String, dynamic>();
  final String? etag = args['etag'] as String?;

  final ProxyConfig proxy = ProxyConfig.fromJson(proxyJson);
  final int segmentLength = end < 0 ? -1 : end - start + 1;
  final File partFile = File(partPath);

  try {
    await partFile.parent.create(recursive: true);
    int existing = 0;
    if (await partFile.exists()) {
      existing = await partFile.length();
    }
    if (segmentLength > 0 && existing > segmentLength) {
      await partFile.writeAsBytes(<int>[]);
      existing = 0;
    }

    final int maxAttempts = maxRetries + 1;
    Object? lastError;
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      if (aborted) break;
      try {
        await _downloadAttempt(
          url: url,
          partFile: partFile,
          start: start,
          end: end,
          existing: existing,
          proxy: proxy,
          timeoutSeconds: timeoutSeconds,
          speedLimitKbps: speedLimitKbps,
          etag: etag,
          index: index,
          replyPort: replyPort,
          isAborted: () => aborted,
        );
        final int finalLength = await partFile.length();
        if (segmentLength < 0 || finalLength >= segmentLength) {
          replyPort.send(<String, dynamic>{
            'type': 'done',
            'index': index,
            'downloaded': finalLength,
          });
          return;
        }
        lastError = NetworkException('分段数据不完整 ($finalLength/$segmentLength)');
      } catch (error) {
        if (aborted || error is _Aborted) break;
        lastError = error;
        if (error is NetworkException && !error.retryable) {
          break;
        }
      }
      await Future<void>.delayed(Duration(milliseconds: 300 * attempt * attempt));
      if (await partFile.exists()) {
        existing = await partFile.length();
      }
    }

    if (aborted) {
      replyPort.send(<String, dynamic>{'type': 'aborted', 'index': index});
    } else {
      replyPort.send(<String, dynamic>{
        'type': 'error',
        'index': index,
        'message': '$lastError',
      });
    }
  } catch (error) {
    replyPort.send(<String, dynamic>{
      'type': 'error',
      'index': index,
      'message': '$error',
    });
  } finally {
    await subscription.cancel();
    commandPort.close();
  }
}

Future<void> _downloadAttempt({
  required String url,
  required File partFile,
  required int start,
  required int end,
  required int existing,
  required ProxyConfig proxy,
  required int timeoutSeconds,
  required int speedLimitKbps,
  required String? etag,
  required int index,
  required SendPort replyPort,
  required bool Function() isAborted,
}) async {
  final int absoluteStart = start + existing;
  final String rangeValue = end < 0
      ? 'bytes=$absoluteStart-'
      : 'bytes=$absoluteStart-$end';

  final BoostHttpClient client = BoostHttpClient(
    proxy: proxy,
    timeout: Duration(seconds: timeoutSeconds),
  );

  HttpAttempt attempt;
  try {
    attempt = await client.send(
      Uri.parse(url),
      headers: <String, String>{
        'Range': rangeValue,
        if (etag != null && etag.isNotEmpty) 'If-Range': etag,
      },
    );
  } on NetworkException {
    rethrow;
  }

  int skip = 0;
  final int status = attempt.head.statusCode;
  if (end >= 0 && status == 200) {
    // 服务器忽略了 Range：从头开始返回，需要跳过已下载的部分。
    skip = absoluteStart;
  } else if (status != 206 && status != 200) {
    attempt.abort();
    throw NetworkException(
      'HTTP $status',
      statusCode: status,
      retryable: status >= 500 || status == 408 || status == 429 || status == 403,
    );
  } else if (end < 0 && status != 200 && status != 206) {
    attempt.abort();
    throw NetworkException('HTTP $status', statusCode: status);
  }

  final RandomAccessFile raf = await partFile.open(mode: FileMode.append);
  int written = 0;
  int lastReport = 0;
  final Stopwatch speedWatch = Stopwatch()..start();
  try {
    while (true) {
      if (isAborted()) {
        attempt.abort();
        throw const _Aborted();
      }
      final Uint8List? chunk = await attempt.body.next();
      if (chunk == null) break;
      Uint8List data = chunk;
      if (skip > 0) {
        if (chunk.length <= skip) {
          skip -= chunk.length;
          continue;
        }
        data = chunk.sublist(skip);
        skip = 0;
      }
      await raf.writeFrom(data);
      written += data.length;

      if (end >= 0 && existing + written >= end - start + 1) break;

      if (speedLimitKbps > 0) {
        final double rate = speedLimitKbps * 1024;
        final int expectedMs = (written / rate * 1000).round();
        final int actualMs = speedWatch.elapsedMilliseconds;
        if (expectedMs > actualMs) {
          await Future<void>.delayed(Duration(milliseconds: expectedMs - actualMs));
        }
      }

      final int now = DateTime.now().millisecondsSinceEpoch;
      if (now - lastReport >= 250) {
        lastReport = now;
        replyPort.send(<String, dynamic>{
          'type': 'progress',
          'index': index,
          'downloaded': existing + written,
        });
      }
    }
    await raf.flush();
  } finally {
    await raf.close();
    attempt.abort();
  }

  replyPort.send(<String, dynamic>{
    'type': 'progress',
    'index': index,
    'downloaded': existing + written,
  });
}
