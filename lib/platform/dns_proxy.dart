import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/net/proxy_config.dart';

/// Android 本机 DNS 代理桥：由原生侧启动 127.0.0.1 HTTP 代理，并通过
/// androidx.webkit ProxyController 把内置 WebView 的流量交给该代理。
class DnsProxyBridge {
  const DnsProxyBridge();

  static const MethodChannel _channel = MethodChannel(
    'com.xmper.github_boost_downloader/dns',
  );

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  /// WebView 是否支持应用级代理覆盖（PROXY_OVERRIDE）。
  Future<bool> isSupported() async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('webViewProxySupported') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// 启动（或复用）本机代理，返回监听端口。
  Future<int?> start() async {
    if (!_isAndroid) return null;
    try {
      return await _channel.invokeMethod<int>('start');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> stop() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on PlatformException {
      // 代理已停止
    } on MissingPluginException {
      // 非 Android 平台
    }
  }

  /// 下发「域名 -> 按延迟排序的 IP 候选」映射，并叠加可选的 HTTP/HTTPS 代理通道。
  Future<void> setHosts(
    Map<String, List<String>> hosts, {
    ProxyConfig? proxy,
  }) async {
    if (!_isAndroid) return;
    final Map<String, Object?> payload = <String, Object?>{'hosts': hosts};
    if (proxy != null &&
        (proxy.type == ProxyType.http || proxy.type == ProxyType.https) &&
        proxy.host.isNotEmpty &&
        proxy.port > 0) {
      payload['proxyType'] = proxy.type.name;
      payload['proxyHost'] = proxy.host;
      payload['proxyPort'] = proxy.port;
      payload['proxyUsername'] = proxy.username;
      payload['proxyPassword'] = proxy.password;
    }
    try {
      await _channel.invokeMethod<void>('setHosts', payload);
    } on PlatformException {
      // 忽略：代理未启动时原生侧会缓存候选
    } on MissingPluginException {
      // 非 Android 平台
    }
  }

  /// 让应用内 WebView 使用本机代理；返回是否设置成功。
  Future<bool> applyWebViewProxy(int port) async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('applyWebViewProxy', <String, Object?>{
            'port': port,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> clearWebViewProxy() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('clearWebViewProxy');
    } on PlatformException {
      // 未设置过代理
    } on MissingPluginException {
      // 非 Android 平台
    }
  }

  /// 原生代理运行状态。
  Future<Map<String, Object?>?> status() async {
    if (!_isAndroid) return null;
    try {
      return await _channel.invokeMapMethod<String, Object?>('status');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
