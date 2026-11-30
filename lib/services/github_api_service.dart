import 'dart:convert';

import '../core/net/http_client.dart';
import '../core/net/proxy_config.dart';
import '../core/utils/logger.dart';

class GithubAsset {
  const GithubAsset({
    required this.name,
    required this.downloadUrl,
    required this.size,
  });

  final String name;
  final String downloadUrl;
  final int size;
}

class GithubReleaseInfo {
  const GithubReleaseInfo({
    required this.tag,
    required this.name,
    required this.publishedAt,
    required this.assets,
  });

  final String tag;
  final String? name;
  final DateTime? publishedAt;
  final List<GithubAsset> assets;

  GithubAsset? assetByName(String? assetName) {
    if (assetName == null) return null;
    for (final GithubAsset asset in assets) {
      if (asset.name == assetName) return asset;
    }
    return null;
  }
}

/// GitHub REST API 访问（可选 Token 以避免限流）。
class GithubApiService {
  GithubApiService({
    required this.readProxy,
    required this.readToken,
    required this.readTimeout,
  });

  final ProxyConfig Function() readProxy;
  final String? Function() readToken;
  final Duration Function() readTimeout;

  final Map<String, GithubReleaseInfo?> _releaseCache =
      <String, GithubReleaseInfo?>{};

  BoostHttpClient _client() => BoostHttpClient(
    proxy: readProxy(),
    timeout: readTimeout(),
  );

  Map<String, String> _headers() {
    final Map<String, String> headers = <String, String>{
      'Accept': 'application/vnd.github+json',
      'X-GitHub-Api-Version': '2022-11-28',
    };
    final String? token = readToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<GithubReleaseInfo?> latestRelease(
    String owner,
    String repo, {
    bool force = false,
  }) async {
    final String key = '$owner/$repo';
    if (!force && _releaseCache.containsKey(key)) {
      return _releaseCache[key];
    }
    final Uri uri = Uri.parse(
      'https://api.github.com/repos/$owner/$repo/releases/latest',
    );
    try {
      final HttpAttempt attempt = await _client().send(uri, headers: _headers());
      if (attempt.head.statusCode == 404) {
        await attempt.drain();
        _releaseCache[key] = null;
        return null;
      }
      if (!attempt.head.isSuccess) {
        final int code = attempt.head.statusCode;
        await attempt.drain();
        throw Exception('GitHub API 返回 $code');
      }
      final String text = await attempt.readText(maxBytes: 1024 * 1024);
      final Map<String, dynamic> json =
          jsonDecode(text) as Map<String, dynamic>;
      final List<GithubAsset> assets = <GithubAsset>[];
      for (final dynamic item in (json['assets'] as List<dynamic>? ?? <dynamic>[])) {
        if (item is Map<String, dynamic>) {
          assets.add(
            GithubAsset(
              name: (item['name'] as String?) ?? '',
              downloadUrl: (item['browser_download_url'] as String?) ?? '',
              size: (item['size'] as num?)?.toInt() ?? 0,
            ),
          );
        }
      }
      final GithubReleaseInfo info = GithubReleaseInfo(
        tag: (json['tag_name'] as String?) ?? '',
        name: json['name'] as String?,
        publishedAt: json['published_at'] is String
            ? DateTime.tryParse(json['published_at'] as String)
            : null,
        assets: assets,
      );
      _releaseCache[key] = info;
      return info;
    } catch (error) {
      log.warn('获取 release 失败 $key: $error');
      _releaseCache[key] = null;
      return null;
    }
  }

  void invalidate([String? key]) {
    if (key == null) {
      _releaseCache.clear();
    } else {
      _releaseCache.remove(key);
    }
  }
}
