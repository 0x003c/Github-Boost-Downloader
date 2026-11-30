import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/core/net/ip_prober.dart';

void main() {
  test('可达 IP 按延迟升序，不可达排在最后', () {
    final List<IpLatency> sorted = IpProber.sortByLatency(<IpLatency>[
      const IpLatency('1.1.1.1', null),
      const IpLatency('2.2.2.2', 180),
      const IpLatency('3.3.3.3', 42),
      const IpLatency('4.4.4.4', null),
      const IpLatency('5.5.5.5', 90),
    ]);
    expect(
      sorted.map((IpLatency e) => e.ip).toList(),
      <String>['3.3.3.3', '5.5.5.5', '2.2.2.2', '1.1.1.1', '4.4.4.4'],
    );
    expect(sorted.first.reachable, isTrue);
    expect(sorted.last.reachable, isFalse);
  });

  test('TLS 验证通过的 IP 排在仅 TCP 可达之前', () {
    final List<IpLatency> sorted = IpProber.sortByLatency(<IpLatency>[
      const IpLatency('1.1.1.1', 10),
      const IpLatency('2.2.2.2', 300, verified: true),
      const IpLatency('3.3.3.3', 5, verified: true),
    ]);
    expect(sorted.map((IpLatency e) => e.ip).toList(), <String>[
      '3.3.3.3',
      '2.2.2.2',
      '1.1.1.1',
    ]);
    expect(sorted.first.verified, isTrue);
    expect(sorted.last.verified, isFalse);
  });

  test('空输入返回空列表', () async {
    const IpProber prober = IpProber(timeout: Duration(milliseconds: 200));
    expect(await prober.probe(<String>[]), isEmpty);
  });

  test('全部不可达时保持输入顺序', () {
    final List<IpLatency> sorted = IpProber.sortByLatency(<IpLatency>[
      const IpLatency('192.0.2.1', null),
      const IpLatency('192.0.2.2', null),
    ]);
    expect(sorted.map((IpLatency e) => e.ip).toList(), <String>[
      '192.0.2.1',
      '192.0.2.2',
    ]);
  });
}
