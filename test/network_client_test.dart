@Tags(<String>['network'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/core/net/http_client.dart';
import 'package:github_boost_downloader/core/net/proxy_config.dart';

/// 需要在有网络（或本地代理）的环境下手动执行：
/// flutter test --tags network --dart-define=GBD_PROXY=127.0.0.1:7890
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

  test('HTTPS GET through optional proxy', () async {
    final BoostHttpClient client = BoostHttpClient(
      proxy: proxy,
      timeout: const Duration(seconds: 20),
    );
    final HttpAttempt attempt = await client.send(
      Uri.parse('https://api.github.com/zen'),
      headers: <String, String>{'User-Agent': 'GitHubBoostDownloader-test'},
    );
    final String body = await attempt.readText(maxBytes: 4096);
    // 共享出口 IP 时 GitHub API 可能返回 403 限流，仍说明 TLS 与代理链路正常。
    expect(<int>[200, 403].contains(attempt.head.statusCode), isTrue);
    if (attempt.head.statusCode == 200) {
      expect(body.trim().isNotEmpty, isTrue);
    }
  }, timeout: const Timeout(Duration(seconds: 40)));

  test('Range request returns partial content', () async {
    final BoostHttpClient client = BoostHttpClient(
      proxy: proxy,
      timeout: const Duration(seconds: 20),
    );
    final HttpAttempt attempt = await client.send(
      Uri.parse(
        'https://raw.githubusercontent.com/octocat/Hello-World/master/README',
      ),
      headers: <String, String>{'Range': 'bytes=0-9'},
    );
    expect(attempt.head.statusCode, 206);
    final List<int> bytes = await attempt.readAll(maxBytes: 1024);
    expect(bytes.length, 10);
  }, timeout: const Timeout(Duration(seconds: 40)));

  test('mirror prefix downloads through proxy', () async {
    final BoostHttpClient client = BoostHttpClient(
      proxy: proxy,
      timeout: const Duration(seconds: 20),
    );
    final Uri uri = Uri.parse(
      'https://gh-proxy.com/https://raw.githubusercontent.com/octocat/Hello-World/master/README',
    );
    final HttpAttempt attempt = await client.send(
      uri,
      headers: <String, String>{'Range': 'bytes=0-31'},
    );
    expect(<int>[200, 206].contains(attempt.head.statusCode), isTrue);
    final List<int> bytes = await attempt.readAll(maxBytes: 4096);
    expect(bytes.isNotEmpty, isTrue);
  }, timeout: const Timeout(Duration(seconds: 45)));
}
