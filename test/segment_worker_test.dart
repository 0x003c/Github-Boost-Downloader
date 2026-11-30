@Tags(<String>['network'])
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/core/net/proxy_config.dart';
import 'package:github_boost_downloader/download/segment_worker.dart';

/// 真实网络下的分段 Isolate 集成测试：
/// flutter test --tags network
void main() {
  final String? proxySpec = Platform.environment['GBD_PROXY'];
  ProxyConfig proxy = const ProxyConfig();
  if (proxySpec != null && proxySpec.isNotEmpty) {
    final List<String> parts = proxySpec.split(':');
    proxy = ProxyConfig(
      type: ProxyType.http,
      host: parts.first,
      port: int.tryParse(parts.last) ?? 0,
    );
  }

  Future<Map<String, dynamic>> runWorker({
    required String url,
    required String partPath,
    required int start,
    required int end,
  }) async {
    final ReceivePort replyPort = ReceivePort();
    final Completer<Map<String, dynamic>> completer =
        Completer<Map<String, dynamic>>();
    replyPort.listen((dynamic message) {
      if (message is! Map) return;
      final String type = (message['type'] as String?) ?? '';
      if (type == 'done' || type == 'error' || type == 'aborted') {
        if (!completer.isCompleted) {
          completer.complete(message.cast<String, dynamic>());
        }
      }
    });

    await Isolate.spawn(segmentWorkerMain, <String, dynamic>{
      'replyPort': replyPort.sendPort,
      'index': 0,
      'url': url,
      'partPath': partPath,
      'start': start,
      'end': end,
      'existing': 0,
      'timeoutSeconds': 25,
      'maxRetries': 1,
      'speedLimitKbps': 0,
      'proxy': proxy.toJson(),
      'etag': null,
    });

    final Map<String, dynamic> result = await completer.future.timeout(
      const Duration(seconds: 60),
    );
    replyPort.close();
    return result;
  }

  test('downloads a full small file into part file', () async {
    final Directory dir = await Directory.systemTemp.createTemp('gbd_worker');
    final String path = '${dir.path}/part_0';
    final Map<String, dynamic> result = await runWorker(
      url: 'https://raw.githubusercontent.com/flutter/flutter/master/README.md',
      partPath: path,
      start: 0,
      end: 511,
    );
    expect(result['type'], 'done');
    final File file = File(path);
    expect(await file.exists(), isTrue);
    final int length = await file.length();
    expect(length, 512);
    await dir.delete(recursive: true);
  }, timeout: const Timeout(Duration(seconds: 90)));

  test('resumes from existing bytes', () async {
    final Directory dir = await Directory.systemTemp.createTemp('gbd_resume');
    final String path = '${dir.path}/part_0';
    final File file = File(path);
    await file.writeAsBytes(List<int>.filled(5, 0));
    final Map<String, dynamic> result = await runWorker(
      url: 'https://raw.githubusercontent.com/flutter/flutter/master/README.md',
      partPath: path,
      start: 0,
      end: 511,
    );
    expect(result['type'], 'done');
    expect(await file.length(), 512);
    await dir.delete(recursive: true);
  }, timeout: const Timeout(Duration(seconds: 90)));
}
