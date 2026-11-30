import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'raw_link.dart';

/// SOCKS5 客户端握手（RFC 1928 / RFC 1929），支持无认证与用户名密码认证。
class Socks5Client {
  Socks5Client._();

  static Future<void> negotiate(
    RawLink link, {
    required String host,
    required int port,
    required Duration timeout,
    String? username,
    String? password,
  }) async {
    final bool useAuth = username != null && username.isNotEmpty;
    // 1. 方法协商
    await link.writeBytes(<int>[
      0x05,
      useAuth ? 0x02 : 0x01,
      useAuth ? 0x00 : 0x00,
      if (useAuth) 0x02,
    ]);
    final Uint8List greeting = await link.readExact(2, timeout: timeout);
    if (greeting[0] != 0x05) {
      throw NetworkException('SOCKS5 协议版本不匹配');
    }
    final int method = greeting[1];
    if (method == 0xFF) {
      throw NetworkException('SOCKS5 代理拒绝认证方式');
    }
    if (method == 0x02) {
      final List<int> user = utf8.encode(username ?? '');
      final List<int> pass = utf8.encode(password ?? '');
      if (user.length > 255 || pass.length > 255) {
        throw NetworkException('SOCKS5 用户名或密码过长');
      }
      await link.writeBytes(<int>[
        0x01,
        user.length,
        ...user,
        pass.length,
        ...pass,
      ]);
      final Uint8List authResult = await link.readExact(2, timeout: timeout);
      if (authResult[1] != 0x00) {
        throw NetworkException('SOCKS5 认证失败');
      }
    } else if (method != 0x00) {
      throw NetworkException('SOCKS5 不支持的认证方式: $method');
    }

    // 2. CONNECT 请求（域名寻址）
    final List<int> hostBytes = utf8.encode(host);
    if (hostBytes.length > 255) {
      throw NetworkException('SOCKS5 目标域名过长');
    }
    await link.writeBytes(<int>[
      0x05,
      0x01,
      0x00,
      0x03,
      hostBytes.length,
      ...hostBytes,
      (port >> 8) & 0xFF,
      port & 0xFF,
    ]);

    final Uint8List reply = await link.readExact(4, timeout: timeout);
    if (reply[0] != 0x05) {
      throw NetworkException('SOCKS5 响应版本错误');
    }
    if (reply[1] != 0x00) {
      throw NetworkException(
        'SOCKS5 连接失败: ${_errorText(reply[1])}',
        retryable: _retryable(reply[1]),
      );
    }
    switch (reply[3]) {
      case 0x01:
        await link.readExact(4 + 2, timeout: timeout);
        break;
      case 0x03:
        final Uint8List length = await link.readExact(1, timeout: timeout);
        await link.readExact(length[0] + 2, timeout: timeout);
        break;
      case 0x04:
        await link.readExact(16 + 2, timeout: timeout);
        break;
      default:
        throw NetworkException('SOCKS5 未知地址类型: ${reply[3]}');
    }
  }

  static bool _retryable(int code) => code == 0x01 || code == 0x03 || code == 0x04;

  static String _errorText(int code) {
    switch (code) {
      case 0x01:
        return '代理内部错误';
      case 0x02:
        return '规则禁止';
      case 0x03:
        return '网络不可达';
      case 0x04:
        return '主机不可达';
      case 0x05:
        return '连接被拒绝';
      case 0x06:
        return 'TTL 过期';
      case 0x07:
        return '不支持的命令';
      case 0x08:
        return '不支持的地址类型';
      default:
        return '错误码 $code';
    }
  }
}
