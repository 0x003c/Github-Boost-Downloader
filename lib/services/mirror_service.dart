import 'dart:async';

import '../core/net/connectivity_tester.dart';
import '../core/net/proxy_config.dart';
import '../core/utils/logger.dart';
import '../core/utils/url_utils.dart';
import '../data/models/mirror.dart';
import '../data/repositories/mirror_repository.dart';

/// 镜像探测与择优。结果缓存 10 分钟，设置变更时由调用方失效。
class MirrorService {
  MirrorService(this.repository);

  final MirrorRepository repository;
  DateTime? _lastProbeAt;
  bool _probing = false;

  bool get isProbing => _probing;
  DateTime? get lastProbeAt => _lastProbeAt;

  List<Mirror> get mirrors => repository.mirrors;

  List<Mirror> get enabledMirrors =>
      repository.mirrors.where((Mirror m) => m.enabled).toList();

  String urlFor(Mirror mirror, String originalUrl) =>
      GithubUrlParser.applyMirror(originalUrl, mirror.prefix);

  Mirror? best([
    Iterable<Mirror>? from,
  ]) {
    final List<Mirror> candidates =
        (from ?? enabledMirrors).where((Mirror m) => m.enabled && m.available != false).toList();
    if (candidates.isEmpty) return null;
    final List<Mirror> sorted = List<Mirror>.from(candidates)
      ..sort(_compare);
    return sorted.first;
  }

  /// 并发探测所有启用镜像，写回延迟与可用性。
  Future<List<Mirror>> probeAll({
    required ProxyConfig proxy,
    required int concurrency,
    required Duration timeout,
    bool force = false,
  }) async {
    final DateTime now = DateTime.now();
    if (!force &&
        _lastProbeAt != null &&
        now.difference(_lastProbeAt!) < const Duration(minutes: 10) &&
        repository.mirrors.any((Mirror m) => m.latencyMs != null)) {
      return repository.mirrors;
    }
    if (_probing) return repository.mirrors;
    _probing = true;
    try {
      final List<Mirror> targets = enabledMirrors;
      final Map<String, Mirror> results = <String, Mirror>{};
      int cursor = 0;
      final int workers = concurrency.clamp(1, 16);

      Future<void> worker() async {
        while (true) {
          final int index = cursor++;
          if (index >= targets.length) return;
          final Mirror mirror = targets[index];
          final ProbeResult result = await ConnectivityTester.probeMirror(
            mirrorPrefix: mirror.prefix,
            proxy: proxy,
            timeout: timeout,
          );
          results[mirror.id] = mirror.copyWith(
            latencyMs: result.ok ? result.latencyMs : null,
            available: result.ok,
            supportsRange: result.ok ? result.supportsRange : null,
            lastProbeAt: DateTime.now(),
          );
          if (!result.ok) {
            log.debug('镜像不可用 ${mirror.name}: ${result.message ?? result.statusCode}');
          }
        }
      }

      await Future.wait(<Future<void>>[
        for (int i = 0; i < workers && i < targets.length; i++) worker(),
      ]);

      await repository.applyProbeResults(results);
      _lastProbeAt = DateTime.now();
      final Mirror? bestMirror = best();
      log.info(
        '镜像探测完成，共 ${targets.length} 个，最优 ${bestMirror?.name ?? '无'}',
      );
      return repository.mirrors;
    } finally {
      _probing = false;
    }
  }

  /// 按「可用 → 支持 Range → 延迟」排序的启用镜像（最佳优先）。
  List<Mirror> rankedEnabled() {
    final List<Mirror> list = List<Mirror>.from(enabledMirrors);
    list.sort(_compare);
    return list;
  }

  static int _compare(Mirror a, Mirror b) {
    final bool aAvailable = a.available ?? true;
    final bool bAvailable = b.available ?? true;
    if (aAvailable != bAvailable) return aAvailable ? -1 : 1;
    final bool aRange = a.supportsRange ?? false;
    final bool bRange = b.supportsRange ?? false;
    if (aRange != bRange) return aRange ? -1 : 1;
    return (a.latencyMs ?? 1 << 30).compareTo(b.latencyMs ?? 1 << 30);
  }

  void invalidateCache() {
    _lastProbeAt = null;
  }
}
