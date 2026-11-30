import 'dart:io';

/// 单个 IP 的探测结果。
///
/// [latencyMs] 为 null 表示 TCP 不可达；[verified] 为 true 表示在 TCP 之上
/// 还完成了 TLS 握手（SNI 与证书均匹配目标域名），更接近真实可用性。
class IpLatency {
  const IpLatency(this.ip, this.latencyMs, {this.verified = false});

  final String ip;
  final int? latencyMs;
  final bool verified;

  bool get reachable => latencyMs != null;

  @override
  String toString() => '$ip:${latencyMs ?? '-'}ms${verified ? '✓' : ''}';
}

/// 对候选 IP 做并发探测：先 TCP 连接，可选再做 TLS 握手验证。
class IpProber {
  const IpProber({
    this.port = 443,
    this.timeout = const Duration(seconds: 4),
    this.concurrency = 6,
  });

  final int port;
  final Duration timeout;
  final int concurrency;

  /// 返回排序后的结果：TLS 验证通过 > TCP 可达 > 不可达，同组内按延迟升序。
  Future<List<IpLatency>> probe(
    Iterable<String> ips, {
    String? sniHost,
  }) async {
    final List<String> targets = ips.toSet().toList();
    if (targets.isEmpty) return const <IpLatency>[];
    final List<IpLatency> results = List<IpLatency>.generate(
      targets.length,
      (int index) => IpLatency(targets[index], null),
      growable: false,
    );
    int next = 0;
    final int workers = concurrency < targets.length
        ? concurrency
        : targets.length;

    Future<void> run() async {
      while (true) {
        final int index = next;
        next += 1;
        if (index >= targets.length) return;
        results[index] = await _probeOne(targets[index], sniHost);
      }
    }

    await Future.wait(<Future<void>>[
      for (int i = 0; i < (workers < 1 ? 1 : workers); i++) run(),
    ]);
    return sortByLatency(results);
  }

  Future<IpLatency> _probeOne(String ip, String? sniHost) async {
    final Stopwatch stopwatch = Stopwatch()..start();
    Socket? raw;
    SecureSocket? secure;
    int? tcpMs;
    try {
      raw = await Socket.connect(ip, port, timeout: timeout);
      tcpMs = stopwatch.elapsedMilliseconds;
      final String host = (sniHost ?? '').trim();
      if (host.isEmpty) {
        return IpLatency(ip, tcpMs);
      }
      secure = await SecureSocket.secure(raw, host: host).timeout(timeout);
      stopwatch.stop();
      return IpLatency(ip, stopwatch.elapsedMilliseconds, verified: true);
    } catch (_) {
      // TLS 失败时保留 TCP 延迟，作为「未验证」的候选。
      return IpLatency(ip, tcpMs);
    } finally {
      secure?.destroy();
      raw?.destroy();
    }
  }

  /// TLS 验证通过的优先，其次按延迟升序，不可达排在最后。
  static List<IpLatency> sortByLatency(List<IpLatency> results) {
    final List<IpLatency> copy = List<IpLatency>.of(results);
    copy.sort((IpLatency a, IpLatency b) {
      if (a.verified != b.verified) return a.verified ? -1 : 1;
      final int? left = a.latencyMs;
      final int? right = b.latencyMs;
      if (left == null && right == null) return 0;
      if (left == null) return 1;
      if (right == null) return -1;
      return left.compareTo(right);
    });
    return copy;
  }
}
