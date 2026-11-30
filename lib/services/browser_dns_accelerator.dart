import '../../core/constants/github_hosts.dart';
import '../../core/net/doh_resolver.dart';
import '../../core/net/http_client.dart';
import '../../core/net/ip_prober.dart';
import '../../core/utils/logger.dart';
import '../../data/models/app_settings.dart';
import '../../platform/dns_proxy.dart';

/// 单个域名的优选结果。
class DnsHostEntry {
  const DnsHostEntry({required this.host, required this.ips});

  final String host;

  /// 按延迟升序，不可达的排在后面。
  final List<IpLatency> ips;

  /// 优先返回 TLS 验证通过的最快 IP，其次才是仅 TCP 可达的 IP。
  IpLatency? get best {
    IpLatency? verified;
    IpLatency? reachable;
    for (final IpLatency item in ips) {
      if (!item.reachable) continue;
      if (reachable == null || item.latencyMs! < reachable.latencyMs!) {
        reachable = item;
      }
      if (item.verified &&
          (verified == null || item.latencyMs! < verified.latencyMs!)) {
        verified = item;
      }
    }
    return verified ?? reachable;
  }

  String? get bestIp => best?.ip;

  /// 交给原生代理的候选列表（最多 4 个，TLS 验证过的排在前面）。
  ///
  /// 验证过的 IP 也可能临时失效，因此保留其它 TCP 可达地址作为备选。
  List<String> get candidateIps {
    final List<IpLatency> ordered = <IpLatency>[
      for (final IpLatency item in ips)
        if (item.verified) item,
      for (final IpLatency item in ips)
        if (!item.verified && item.reachable) item,
    ];
    return ordered.take(4).map((IpLatency item) => item.ip).toList();
  }
}

/// DNS 优选整体状态。
class DnsAccelerationState {
  const DnsAccelerationState({
    this.supported = false,
    this.running = false,
    this.busy = false,
    this.port,
    this.updatedAt,
    this.hosts = const <String, DnsHostEntry>{},
    this.error,
  });

  /// 当前平台/WebView 是否支持本机代理。
  final bool supported;

  /// WebView 是否已切到本机代理。
  final bool running;

  /// 探测进行中。
  final bool busy;

  final int? port;
  final DateTime? updatedAt;
  final Map<String, DnsHostEntry> hosts;
  final String? error;

  bool get hasResults => hosts.values.any((DnsHostEntry e) => e.bestIp != null);

  DnsAccelerationState copyWith({
    bool? supported,
    bool? running,
    bool? busy,
    int? port,
    DateTime? updatedAt,
    Map<String, DnsHostEntry>? hosts,
    String? error,
    bool clearError = false,
    bool clearPort = false,
    bool clearUpdatedAt = false,
  }) {
    return DnsAccelerationState(
      supported: supported ?? this.supported,
      running: running ?? this.running,
      busy: busy ?? this.busy,
      port: clearPort ? null : (port ?? this.port),
      updatedAt: clearUpdatedAt ? null : (updatedAt ?? this.updatedAt),
      hosts: hosts ?? this.hosts,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class _CacheEntry {
  _CacheEntry(this.entry, this.at);

  final DnsHostEntry entry;
  final DateTime at;
}

/// DNS 优选编排：DoH 解析 -> 并发延迟探测 -> 下发原生代理。
class BrowserDnsAcceleratorService {
  BrowserDnsAcceleratorService({DnsProxyBridge bridge = const DnsProxyBridge()})
    : _bridge = bridge;

  static const Duration cacheTtl = Duration(minutes: 10);

  final DnsProxyBridge _bridge;
  final Map<String, _CacheEntry> _cache = <String, _CacheEntry>{};
  bool _webViewProxyApplied = false;

  /// 按当前设置应用；[force] 为 true 时忽略缓存重新探测。
  Future<DnsAccelerationState> apply(
    AppSettings settings, {
    bool force = false,
  }) async {
    if (!settings.browserDnsAcceleration) {
      await stop();
      return const DnsAccelerationState(supported: true, running: false);
    }
    if (!await _bridge.isSupported()) {
      return const DnsAccelerationState(
        supported: false,
        running: false,
        error: 'unsupported',
      );
    }

    final Map<String, DnsHostEntry> hosts = await _resolveAll(
      settings,
      force: force,
    );
    final int? port = await _bridge.start();
    if (port == null) {
      return DnsAccelerationState(
        supported: true,
        running: false,
        hosts: hosts,
        error: 'start-failed',
      );
    }
    await _bridge.setHosts(
      <String, List<String>>{
        for (final DnsHostEntry entry in hosts.values)
          if (entry.candidateIps.isNotEmpty) entry.host: entry.candidateIps,
      },
      proxy: settings.proxy,
    );
    if (!_webViewProxyApplied) {
      _webViewProxyApplied = await _bridge.applyWebViewProxy(port);
    }
    log.info(
      'DNS 优选已应用：端口 $port，可用域名 ${hosts.values.where((DnsHostEntry e) => e.bestIp != null).length}',
    );
    return DnsAccelerationState(
      supported: true,
      running: _webViewProxyApplied,
      port: port,
      updatedAt: DateTime.now(),
      hosts: hosts,
      error: _webViewProxyApplied ? null : 'proxy-unsupported',
    );
  }

  /// 关闭 WebView 代理并停止本机代理。
  Future<void> stop() async {
    if (_webViewProxyApplied) {
      await _bridge.clearWebViewProxy();
      _webViewProxyApplied = false;
    }
    await _bridge.stop();
  }

  /// 清空内存缓存（切换 DoH 服务后强制重新解析）。
  void invalidateCache() => _cache.clear();

  Future<Map<String, DnsHostEntry>> _resolveAll(
    AppSettings settings, {
    required bool force,
  }) async {
    final BoostHttpClient client = BoostHttpClient(
      proxy: settings.proxy,
      timeout: const Duration(seconds: 6),
    );
    final DohResolver resolver = DohResolver(
      client: client,
      endpoints: endpointsFor(settings),
      maxAttempts: 2,
    );
    final IpProber prober = IpProber(
      timeout: Duration(seconds: settings.timeoutSeconds.clamp(2, 10)),
      concurrency: 4,
    );

    final Map<String, DnsHostEntry> entries = <String, DnsHostEntry>{};
    await _mapLimited<String>(GithubHosts.all, 4, (String host) async {
      final _CacheEntry? cached = _cache[host];
      if (!force &&
          cached != null &&
          DateTime.now().difference(cached.at) < cacheTtl) {
        entries[host] = cached.entry;
        return;
      }
      final DohLookup lookup = await resolver.resolve(host);
      final List<IpLatency> probes = lookup.ips.isEmpty
          ? const <IpLatency>[]
          : await prober.probe(lookup.ips, sniHost: host);
      final DnsHostEntry entry = DnsHostEntry(host: host, ips: probes);
      entries[host] = entry;
      _cache[host] = _CacheEntry(entry, DateTime.now());
    });
    return entries;
  }

  /// 当前 DoH 服务对应的端点顺序（主服务 + 一个兜底）。
  static List<String> endpointsFor(AppSettings settings) {
    switch (settings.dohProvider) {
      case DohProviderOption.cloudflare:
        return const <String>[DohServices.cloudflare, DohServices.aliyun];
      case DohProviderOption.google:
        return const <String>[DohServices.google, DohServices.aliyun];
      case DohProviderOption.aliyun:
        return const <String>[DohServices.aliyun, DohServices.cloudflare];
      case DohProviderOption.custom:
        final String custom = (settings.customDohUrl ?? '').trim();
        if (custom.isEmpty) return const <String>[DohServices.aliyun];
        return <String>[custom, DohServices.aliyun];
    }
  }

  static Future<void> _mapLimited<T>(
    List<T> items,
    int limit,
    Future<void> Function(T item) task,
  ) async {
    int next = 0;
    Future<void> worker() async {
      while (true) {
        final int index = next;
        next += 1;
        if (index >= items.length) return;
        await task(items[index]);
      }
    }

    final int workers = limit < items.length ? limit : items.length;
    await Future.wait(<Future<void>>[
      for (int i = 0; i < workers; i++) worker(),
    ]);
  }
}
