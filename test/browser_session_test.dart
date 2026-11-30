import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/data/models/browser_session.dart';

void main() {
  test('默认会话为空', () {
    expect(const BrowserSession().isEmpty, isTrue);
    expect(BrowserSession.empty.urls, isEmpty);
  });

  test('编码后可以还原标签页与当前下标', () {
    const BrowserSession session = BrowserSession(
      urls: <String?>[
        'https://github.com/o/r',
        null,
        'https://github.com/o/r/releases',
      ],
      activeIndex: 2,
    );
    final BrowserSession restored = BrowserSession.tryDecode(session.encode())!;
    expect(restored.urls, session.urls);
    expect(restored.activeIndex, 2);
  });

  test('下标越界时收敛到合法范围', () {
    final BrowserSession tooLarge = BrowserSession.fromJson(<String, dynamic>{
      'urls': <String?>['https://github.com/a/b'],
      'activeIndex': 9,
    });
    expect(tooLarge.activeIndex, 0);

    final BrowserSession negative = BrowserSession.fromJson(<String, dynamic>{
      'urls': <String?>['https://github.com/a/b', 'https://github.com/a/c'],
      'activeIndex': -3,
    });
    expect(negative.activeIndex, 0);
  });

  test('空与损坏数据回到默认会话', () {
    expect(BrowserSession.tryDecode(null), isNull);
    expect(BrowserSession.tryDecode(''), isNull);
    expect(BrowserSession.tryDecode('{not json'), isNull);
    expect(BrowserSession.tryDecode('[]'), isNull);
  });

  test('空字符串地址按搜索首页处理', () {
    final BrowserSession session = BrowserSession.fromJson(<String, dynamic>{
      'urls': <String?>['', 'https://github.com/a/b'],
      'activeIndex': 1,
    });
    expect(session.urls.first, isNull);
    expect(session.urls.last, 'https://github.com/a/b');
  });
}
