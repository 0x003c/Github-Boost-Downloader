import 'package:shared_preferences/shared_preferences.dart';

import '../models/browser_session.dart';

/// 浏览器会话的持久化：默认写入 SharedPreferences，测试可用内存模式。
class BrowserSessionRepository {
  BrowserSessionRepository(this._prefs);

  /// 无持久化能力的实例（未注入存储时使用，例如组件测试）。
  BrowserSessionRepository.memory() : _prefs = null;

  static const String _key = 'browser_session_v1';

  final SharedPreferences? _prefs;
  String? _memory;

  BrowserSession load() {
    final String? raw = _prefs?.getString(_key) ?? _memory;
    return BrowserSession.tryDecode(raw) ?? BrowserSession.empty;
  }

  Future<void> save(BrowserSession session) async {
    final String raw = session.encode();
    _memory = raw;
    await _prefs?.setString(_key, raw);
  }

  Future<void> clear() async {
    _memory = null;
    await _prefs?.remove(_key);
  }
}
