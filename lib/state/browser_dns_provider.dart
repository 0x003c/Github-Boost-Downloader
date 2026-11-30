import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/dns_proxy.dart';
import '../services/browser_dns_accelerator.dart';
import 'providers.dart';

final Provider<DnsProxyBridge> dnsProxyBridgeProvider =
    Provider<DnsProxyBridge>((Ref ref) => const DnsProxyBridge());

final NotifierProvider<BrowserDnsAccelerator, DnsAccelerationState>
browserDnsAcceleratorProvider =
    NotifierProvider<BrowserDnsAccelerator, DnsAccelerationState>(
      BrowserDnsAccelerator.new,
    );

/// DNS 优选控制器：根据设置启停本机代理，并维护探测结果。
class BrowserDnsAccelerator extends Notifier<DnsAccelerationState> {
  BrowserDnsAcceleratorService? _engine;
  bool _busy = false;

  BrowserDnsAcceleratorService get _service =>
      _engine ??= BrowserDnsAcceleratorService(
        bridge: ref.read(dnsProxyBridgeProvider),
      );

  @override
  DnsAccelerationState build() => const DnsAccelerationState();

  /// 设置变更后调用：开启则确保代理就绪，关闭则清理。
  Future<void> applySettings() async {
    if (!ref.read(settingsProvider).browserDnsAcceleration) {
      await stop();
      return;
    }
    await ensureRunning();
  }

  /// 确保代理已启动且已探测出可用 IP。[force] 为 true 时忽略缓存。
  Future<void> ensureRunning({bool force = false}) async {
    if (_busy) return;
    _busy = true;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final DnsAccelerationState result = await _service.apply(
        ref.read(settingsProvider),
        force: force,
      );
      state = DnsAccelerationState(
        supported: result.supported,
        running: result.running,
        port: result.port,
        updatedAt: result.updatedAt,
        hosts: result.hosts,
        error: result.error,
      );
    } catch (error) {
      state = state.copyWith(
        busy: false,
        running: false,
        error: error.toString(),
      );
    } finally {
      _busy = false;
    }
  }

  /// 手动重新探测（忽略缓存）。
  Future<void> refresh() async {
    _service.invalidateCache();
    await ensureRunning(force: true);
  }

  Future<void> stop() async {
    if (_busy) return;
    _busy = true;
    try {
      await _service.stop();
      state = const DnsAccelerationState(supported: true, running: false);
    } finally {
      _busy = false;
    }
  }
}
