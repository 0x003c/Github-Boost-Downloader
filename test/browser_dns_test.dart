import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/core/net/doh_resolver.dart';
import 'package:github_boost_downloader/core/net/ip_prober.dart';
import 'package:github_boost_downloader/data/models/app_settings.dart';
import 'package:github_boost_downloader/services/browser_dns_accelerator.dart';

void main() {
  test('DoH 端点跟随设置并提供兜底', () {
    expect(
      BrowserDnsAcceleratorService.endpointsFor(
        const AppSettings(dohProvider: DohProviderOption.aliyun),
      ).first,
      DohServices.aliyun,
    );
    expect(
      BrowserDnsAcceleratorService.endpointsFor(
        const AppSettings(dohProvider: DohProviderOption.cloudflare),
      ),
      <String>[DohServices.cloudflare, DohServices.aliyun],
    );
    final List<String> custom = BrowserDnsAcceleratorService.endpointsFor(
      const AppSettings(
        dohProvider: DohProviderOption.custom,
        customDohUrl: 'https://doh.example.com/resolve',
      ),
    );
    expect(custom.first, 'https://doh.example.com/resolve');
    expect(custom.last, DohServices.aliyun);
  });

  test('自定义 DoH 为空时退回内置服务', () {
    expect(
      BrowserDnsAcceleratorService.endpointsFor(
        const AppSettings(dohProvider: DohProviderOption.custom),
      ),
      <String>[DohServices.aliyun],
    );
  });

  test('优选主机条目取最快可达 IP 与候选列表', () {
    const DnsHostEntry entry = DnsHostEntry(
      host: 'github.com',
      ips: <IpLatency>[
        IpLatency('1.1.1.1', null),
        IpLatency('2.2.2.2', 120),
        IpLatency('3.3.3.3', 60),
        IpLatency('4.4.4.4', 80),
        IpLatency('5.5.5.5', 90),
      ],
    );
    expect(entry.best?.ip, '3.3.3.3', reason: '取可达项中延迟最低的 IP');
    expect(entry.bestIp, '3.3.3.3');
    expect(entry.candidateIps.length, 4);
  });

  test('TLS 验证通过的 IP 优先于更快的裸 TCP IP', () {
    const DnsHostEntry entry = DnsHostEntry(
      host: 'raw.githubusercontent.com',
      ips: <IpLatency>[
        IpLatency('1.1.1.1', 20),
        IpLatency('2.2.2.2', 260, verified: true),
      ],
    );
    expect(entry.bestIp, '2.2.2.2');
    expect(entry.candidateIps, <String>['2.2.2.2', '1.1.1.1'], reason: '验证过的在前，其余可达 IP 作为备选');
  });

  test('全部不可达时没有最优 IP', () {
    const DnsHostEntry entry = DnsHostEntry(
      host: 'github.com',
      ips: <IpLatency>[IpLatency('1.1.1.1', null)],
    );
    expect(entry.best, isNull);
    expect(entry.bestIp, isNull);
  });

  test('状态 copyWith 可以清除端口与错误', () {
    final DnsAccelerationState state = const DnsAccelerationState(
      supported: true,
      running: true,
      port: 4567,
      error: 'boom',
    );
    expect(state.copyWith(clearPort: true, clearError: true).port, isNull);
    expect(state.copyWith(clearPort: true, clearError: true).error, isNull);
    expect(state.copyWith(busy: true).busy, isTrue);
  });
}
