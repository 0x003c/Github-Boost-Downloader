import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/net/proxy_config.dart';
import '../../core/utils/logger.dart';
import '../models/app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._prefs, {FlutterSecureStorage? secureStorage})
    : _secure = secureStorage ?? const FlutterSecureStorage();

  static const String _key = 'app_settings_v1';
  static const String _tokenKey = 'github_token';
  static const String _proxyPasswordKey = 'proxy_password';

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;

  Future<AppSettings> load() async {
    AppSettings settings = const AppSettings();
    final String? raw = _prefs.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final Map<String, dynamic> json =
            jsonDecode(raw) as Map<String, dynamic>;
        settings = AppSettings.fromJson(json);
      } catch (error) {
        log.warn('设置解析失败，使用默认值: $error');
      }
    }

    try {
      final String? token = await _secure.read(key: _tokenKey);
      final String? proxyPassword = await _secure.read(key: _proxyPasswordKey);
      settings = settings.copyWith(
        githubToken: (token == null || token.isEmpty) ? null : token,
        proxy: settings.proxy.copyWith(password: proxyPassword),
      );
    } catch (error) {
      log.warn('读取安全存储失败（可能平台不支持）: $error');
    }
    return settings;
  }

  Future<void> save(AppSettings settings) async {
    await _prefs.setString(_key, settings.encode());
    try {
      final String? token = settings.githubToken;
      if (token == null || token.isEmpty) {
        await _secure.delete(key: _tokenKey);
      } else {
        await _secure.write(key: _tokenKey, value: token);
      }
      final String? password = settings.proxy.password;
      if (password == null || password.isEmpty) {
        await _secure.delete(key: _proxyPasswordKey);
      } else {
        await _secure.write(key: _proxyPasswordKey, value: password);
      }
    } catch (error) {
      log.warn('写入安全存储失败: $error');
    }
  }

  Future<void> saveProxyPassword(String? password) async {
    try {
      if (password == null || password.isEmpty) {
        await _secure.delete(key: _proxyPasswordKey);
      } else {
        await _secure.write(key: _proxyPasswordKey, value: password);
      }
    } catch (error) {
      log.warn('写入代理密码失败: $error');
    }
  }

  ProxyConfig proxyWithPassword(AppSettings settings) => settings.proxy;
}
