import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/core/net/doh_resolver.dart';

void main() {
  test('解析 DoH JSON 中的 A 记录', () {
    const String body = '''
{
  "Status": 0,
  "Answer": [
    {"name": "github.com.", "type": 1, "TTL": 60, "data": "20.205.243.166"},
    {"name": "github.com.", "type": 28, "TTL": 60, "data": "2606:50c0:8000::154"},
    {"name": "github.com.", "type": 1, "TTL": 60, "data": "140.82.121.4"},
    {"name": "github.com.", "type": 1, "TTL": 60, "data": "140.82.121.4"}
  ]
}
''';
    final Set<String> ips = DohResolver.parseAnswerIps(body);
    expect(ips, containsAll(<String>['20.205.243.166', '140.82.121.4']));
    expect(ips.length, 2, reason: '去重且忽略 AAAA 记录');
  });

  test('忽略非 IP 与非法记录', () {
    const String body = '''
{
  "Answer": [
    {"type": 1, "data": "999.1.1.1"},
    {"type": 1, "data": "not-an-ip"},
    {"type": 5, "data": "example.com."}
  ]
}
''';
    expect(DohResolver.parseAnswerIps(body), isEmpty);
  });

  test('非 JSON 或缺少 Answer 时返回空集合', () {
    expect(DohResolver.parseAnswerIps('<html></html>'), isEmpty);
    expect(DohResolver.parseAnswerIps('{"Status": 3}'), isEmpty);
    expect(DohResolver.parseAnswerIps('[]'), isEmpty);
  });

  test('拼接 DoH 查询地址会合并已有参数', () {
    final Uri uri = DohResolver.buildQueryUri(
      'https://dns.alidns.com/resolve',
      'raw.githubusercontent.com',
    );
    expect(uri.host, 'dns.alidns.com');
    expect(uri.queryParameters['name'], 'raw.githubusercontent.com');
    expect(uri.queryParameters['type'], 'A');
  });

  test('自定义 DoH 地址支持 {name} 占位符', () {
    final Uri uri = DohResolver.buildQueryUri(
      'https://doh.example.com/resolve?host={name}&type=A',
      'github.com',
    );
    expect(uri.queryParameters['host'], 'github.com');
    expect(uri.queryParameters['type'], 'A');
  });

  test('IPv4 校验覆盖边界值', () {
    expect(DohResolver.isIpv4('0.0.0.0'), isTrue);
    expect(DohResolver.isIpv4('255.255.255.255'), isTrue);
    expect(DohResolver.isIpv4('256.0.0.1'), isFalse);
    expect(DohResolver.isIpv4('1.2.3'), isFalse);
    expect(DohResolver.isIpv4('1.2.3.4.5'), isFalse);
    expect(DohResolver.isIpv4('a.b.c.d'), isFalse);
  });
}
