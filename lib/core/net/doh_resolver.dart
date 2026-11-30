import 'dart:convert';
import 'dart:typed_data';

import '../utils/logger.dart';
import 'http_client.dart';
import 'http_response.dart';

/// 内置 DoH（DNS over HTTPS）JSON 接口地址。
class DohServices {
  DohServices._();

  static const String cloudflare = 'https://cloudflare-dns.com/dns-query';
  static const String google = 'https://dns.google/resolve';
  static const String aliyun = 'https://dns.alidns.com/resolve';

  /// 除主服务外的兜底顺序（主服务不可达时依次尝试）。
  static const List<String> builtIn = <String>[cloudflare, google, aliyun];
}

/// 一次域名解析的结果：合并多个 DoH 端点返回的 A 记录。
class DohLookup {
  const DohLookup({required this.host, required this.ips, this.error});

  final String host;
  final Set<String> ips;

  /// 所有端点都失败时的错误描述；部分成功时为 null。
  final String? error;

  bool get isEmpty => ips.isEmpty;

  DohLookup merge(DohLookup other) {
    final Set<String> merged = <String>{...ips, ...other.ips};
    return DohLookup(
      host: host,
      ips: merged,
      error: merged.isEmpty ? (error ?? other.error) : null,
    );
  }
}

/// 通过 DoH 解析域名 IPv4 地址，用于后续的连通性/延迟优选。
class DohResolver {
  const DohResolver({
    required this.client,
    this.endpoints = const <String>[DohServices.aliyun],
    this.maxAttempts = 2,
  });

  final BoostHttpClient client;

  /// 完整 JSON 端点地址（不含 name/type 查询参数）。
  final List<String> endpoints;

  /// 最多尝试几个端点，避免网络差时串行等待过久。
  final int maxAttempts;

  /// 并行查询多个端点并合并结果；全部失败时 [DohLookup.error] 非空。
  ///
  /// 合并多源结果可以拿到更多候选 IP，便于后续延迟探测挑选。
  Future<DohLookup> resolve(String host) async {
    final List<String> targets = endpoints.take(maxAttempts).toList();
    if (targets.isEmpty) {
      return DohLookup(host: host, ips: const <String>{}, error: 'no endpoint');
    }
    final List<DohLookup> lookups = await Future.wait<DohLookup>(
      targets.map((String endpoint) => _resolveWith(endpoint, host)),
    );
    DohLookup result = DohLookup(host: host, ips: const <String>{});
    for (final DohLookup lookup in lookups) {
      result = result.merge(lookup);
    }
    return result;
  }

  Future<DohLookup> _resolveWith(String endpoint, String host) async {
    try {
      final Uri uri = buildQueryUri(endpoint, host);
      final ({HttpResponseHead head, Uint8List bytes}) response = await client
          .getBytes(
            uri,
            headers: const <String, String>{'Accept': 'application/dns-json'},
            maxBytes: 512 * 1024,
          );
      if (!response.head.isSuccess) {
        return DohLookup(
          host: host,
          ips: const <String>{},
          error: 'HTTP ${response.head.statusCode}',
        );
      }
      final Set<String> ips = parseAnswerIps(utf8.decode(response.bytes));
      return DohLookup(host: host, ips: ips);
    } catch (error) {
      log.debug('DoH 解析 $host 失败（$endpoint）: $error');
      return DohLookup(
        host: host,
        ips: const <String>{},
        error: error.toString(),
      );
    }
  }

  /// 拼接 DoH 查询地址；自定义地址可使用 `{name}` 占位符。
  static Uri buildQueryUri(String endpoint, String host) {
    final String encodedHost = Uri.encodeQueryComponent(host);
    if (endpoint.contains('{name}')) {
      return Uri.parse(endpoint.replaceAll('{name}', encodedHost));
    }
    final Uri base = Uri.parse(endpoint);
    final Map<String, String> query = <String, String>{
      ...base.queryParameters,
      'name': host,
      'type': 'A',
    };
    return base.replace(queryParameters: query);
  }

  /// 从 DoH JSON（RFC 8484 JSON 形式）中提取 A 记录。
  static Set<String> parseAnswerIps(String body) {
    final Set<String> ips = <String>{};
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      // DoH 被劫持时可能返回 HTML，按失败处理。
      return ips;
    }
    if (decoded is! Map<String, dynamic>) return ips;
    final Object? answers = decoded['Answer'];
    if (answers is! List) return ips;
    for (final Object? answer in answers) {
      if (answer is! Map) continue;
      final int? type = (answer['type'] as num?)?.toInt();
      final Object? data = answer['data'];
      if (type != 1 || data is! String) continue;
      if (isIpv4(data)) ips.add(data);
    }
    return ips;
  }

  /// 简单 IPv4 合法性校验（排除 DoH 污染数据中的非 IP 字符串）。
  static bool isIpv4(String value) {
    final List<String> parts = value.split('.');
    if (parts.length != 4) return false;
    for (final String part in parts) {
      if (part.isEmpty || part.length > 3) return false;
      final int? octet = int.tryParse(part);
      if (octet == null || octet < 0 || octet > 255) return false;
    }
    return true;
  }
}
