import 'dart:convert';

/// 代理类型。
enum ProxyType {
  none,
  http,
  https,
  socks5;

  static ProxyType fromName(String? name) {
    return ProxyType.values.firstWhere(
      (ProxyType type) => type.name == name,
      orElse: () => ProxyType.none,
    );
  }
}

/// 本地代理配置，可被下载、探测、API 请求统一复用。
class ProxyConfig {
  const ProxyConfig({
    this.type = ProxyType.none,
    this.host = '',
    this.port = 0,
    this.username,
    this.password,
  });

  final ProxyType type;
  final String host;
  final int port;
  final String? username;
  final String? password;

  bool get enabled => type != ProxyType.none;
  bool get isValid => !enabled || (host.trim().isNotEmpty && port > 0);
  String get authority => '$host:$port';

  String get scheme {
    switch (type) {
      case ProxyType.none:
        return 'direct';
      case ProxyType.http:
        return 'http';
      case ProxyType.https:
        return 'http';
      case ProxyType.socks5:
        return 'socks5';
    }
  }

  /// HTTP 代理的 Basic 认证头值。
  String? get basicAuthHeader {
    final String? user = username;
    if (user == null || user.isEmpty) return null;
    final String raw = '$user:${password ?? ''}';
    return 'Basic ${base64Encode(utf8.encode(raw))}';
  }

  ProxyConfig copyWith({
    ProxyType? type,
    String? host,
    int? port,
    String? username,
    String? password,
    bool clearCredentials = false,
  }) {
    return ProxyConfig(
      type: type ?? this.type,
      host: host ?? this.host,
      port: port ?? this.port,
      username: clearCredentials ? null : (username ?? this.username),
      password: clearCredentials ? null : (password ?? this.password),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'type': type.name,
      'host': host,
      'port': port,
      'username': username,
      'password': password,
    };
  }

  Map<String, dynamic> toJsonSafe() {
    return <String, dynamic>{
      'type': type.name,
      'host': host,
      'port': port,
      'username': username,
    };
  }

  factory ProxyConfig.fromJson(Map<String, dynamic> json) {
    return ProxyConfig(
      type: ProxyType.fromName(json['type'] as String?),
      host: (json['host'] as String?) ?? '',
      port: (json['port'] as num?)?.toInt() ?? 0,
      username: json['username'] as String?,
      password: json['password'] as String?,
    );
  }

  @override
  String toString() => enabled ? '$scheme://$authority' : 'direct';
}
