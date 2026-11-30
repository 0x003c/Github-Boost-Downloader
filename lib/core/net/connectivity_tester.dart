import 'dart:io';

import '../constants/settings_defaults.dart';
import '../utils/logger.dart';
import 'http_client.dart';
import 'proxy_config.dart';
import 'raw_link.dart';

class ProbeResult {
  const ProbeResult({
    required this.ok,
    required this.latencyMs,
    this.statusCode,
    this.message,
    this.supportsRange = false,
  });

  final bool ok;
  final int latencyMs;
  final int? statusCode;
  final String? message;

  /// 镜像是否支持 Range 分段（返回 206）。
  final bool supportsRange;

  static const ProbeResult failure = ProbeResult(
    ok: false,
    latencyMs: 0,
    message: 'unavailable',
  );
}

/// 代理连通性测试与镜像探测的公共入口。
class ConnectivityTester {
  ConnectivityTester._();

  static const String defaultTestUrl = 'https://api.github.com/zen';

  /// 通过指定代理访问 [url]，返回耗时与状态码。
  static Future<ProbeResult> test({
    required ProxyConfig proxy,
    Duration timeout = const Duration(seconds: 15),
    String url = defaultTestUrl,
  }) async {
    if (!proxy.isValid) {
      return const ProbeResult(
        ok: false,
        latencyMs: 0,
        message: 'invalidProxy',
      );
    }
    final BoostHttpClient client = BoostHttpClient(
      proxy: proxy,
      timeout: timeout,
    );
    final Stopwatch stopwatch = Stopwatch()..start();
    try {
      final HttpAttempt attempt = await client.send(Uri.parse(url));
      final bool ok = attempt.head.isSuccess;
      await attempt.drain();
      stopwatch.stop();
      log.info('代理测试 ${proxy.enabled ? proxy.scheme : 'direct'} '
          '${ok ? '成功' : '失败(${attempt.head.statusCode})'} '
          '${stopwatch.elapsedMilliseconds}ms');
      return ProbeResult(
        ok: ok,
        latencyMs: stopwatch.elapsedMilliseconds,
        statusCode: attempt.head.statusCode,
      );
    } on NetworkException catch (error) {
      stopwatch.stop();
      log.warn('代理测试失败: $error');
      return ProbeResult(
        ok: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        message: error.message,
      );
    } on SocketException catch (error) {
      stopwatch.stop();
      log.warn('代理测试套接字错误: ${error.message}');
      return ProbeResult(
        ok: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        message: error.message,
      );
    } catch (error) {
      stopwatch.stop();
      log.warn('代理测试异常: $error');
      return ProbeResult(
        ok: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        message: '$error',
      );
    }
  }

  /// 探测镜像：对内置探针文件做小范围 Range 请求，按 TTFB 评分。
  static Future<ProbeResult> probeMirror({
    required String mirrorPrefix,
    required ProxyConfig proxy,
    required Duration timeout,
  }) async {
    final String url = '${mirrorPrefix.endsWith('/') ? mirrorPrefix : '$mirrorPrefix/'}'
        '${DefaultMirrors.probeUrl}';
    final Stopwatch stopwatch = Stopwatch()..start();
    final BoostHttpClient client = BoostHttpClient(
      proxy: proxy,
      timeout: timeout,
    );
    try {
      final HttpAttempt attempt = await client.send(
        Uri.parse(url),
        headers: <String, String>{'Range': 'bytes=0-255'},
      );
      final bool ok = attempt.head.isSuccess || attempt.head.statusCode == 206;
      final bool supportsRange = attempt.head.statusCode == 206;
      await attempt.drain();
      stopwatch.stop();
      return ProbeResult(
        ok: ok,
        latencyMs: stopwatch.elapsedMilliseconds,
        statusCode: attempt.head.statusCode,
        supportsRange: supportsRange,
      );
    } catch (error) {
      stopwatch.stop();
      return ProbeResult(
        ok: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        message: '$error',
      );
    }
  }
}
