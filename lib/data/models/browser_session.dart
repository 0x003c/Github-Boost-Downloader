import 'dart:convert';

/// 内置浏览器的会话快照：按标签页顺序记录地址，null 表示搜索首页。
class BrowserSession {
  const BrowserSession({
    this.urls = const <String?>[],
    this.activeIndex = 0,
  });

  static const BrowserSession empty = BrowserSession();

  final List<String?> urls;

  /// 处于前台标签页的下标。
  final int activeIndex;

  bool get isEmpty => urls.isEmpty;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'urls': urls,
    'activeIndex': activeIndex,
  };

  String encode() => jsonEncode(toJson());

  factory BrowserSession.fromJson(Map<String, dynamic> json) {
    final List<Object?> rawUrls =
        (json['urls'] as List<Object?>?) ?? const <Object?>[];
    final List<String?> urls = <String?>[
      for (final Object? value in rawUrls)
        value is String && value.isNotEmpty ? value : null,
    ];
    final int active = (json['activeIndex'] as num?)?.toInt() ?? 0;
    final int index = urls.isEmpty
        ? 0
        : (active < 0 ? 0 : (active >= urls.length ? urls.length - 1 : active));
    return BrowserSession(urls: urls, activeIndex: index);
  }

  /// 解析持久化的会话字符串，内容损坏时返回 null。
  static BrowserSession? tryDecode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return BrowserSession.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }
}
