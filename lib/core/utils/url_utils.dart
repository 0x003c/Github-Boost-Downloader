/// GitHub 链接类型。
enum GithubLinkKind {
  repository,
  releasePage,
  releaseAsset,
  archive,
  raw,
  blob,
  other;

  bool get isDownloadable =>
      this == GithubLinkKind.releaseAsset ||
      this == GithubLinkKind.archive ||
      this == GithubLinkKind.raw;
}

/// 解析后的 GitHub 链接信息。
class GithubLinkInfo {
  const GithubLinkInfo({
    required this.uri,
    required this.kind,
    this.owner,
    this.repo,
    this.tag,
    this.branch,
    this.filePath,
    this.fileName,
  });

  final Uri uri;
  final GithubLinkKind kind;
  final String? owner;
  final String? repo;
  final String? tag;
  final String? branch;
  final String? filePath;
  final String? fileName;

  String? get repositorySlug =>
      (owner == null || repo == null) ? null : '$owner/$repo';

  bool get isDownloadable => kind.isDownloadable;

  /// 规范化后的原始下载链接。
  String get originalUrl => uri.toString();
}

class GithubUrlParser {
  GithubUrlParser._();

  static final RegExp _githubHost = RegExp(
    r'(^|\.)github\.com$|(^|\.)githubusercontent\.com$|(^|\.)githubassets\.com$',
    caseSensitive: false,
  );

  static bool looksLikeGithub(String value) {
    final Uri? uri = parseUri(value);
    if (uri == null) return false;
    return _githubHost.hasMatch(uri.host);
  }

  /// 是否允许走内置下载。
  ///
  /// 除直接的 GitHub 域名外，也接受被镜像前缀包裹的 GitHub 链接
  /// （例如 `https://ghproxy.net/https://github.com/...`）。
  static bool isDownloadSource(String value) {
    if (looksLikeGithub(value)) return true;
    final String lower = value.trim().toLowerCase();
    return lower.contains('github.com/') ||
        lower.contains('githubusercontent.com/') ||
        lower.contains('codeload.github.com/');
  }

  static Uri? parseUri(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final String withScheme =
        trimmed.startsWith('http://') || trimmed.startsWith('https://')
        ? trimmed
        : 'https://$trimmed';
    final Uri? uri = Uri.tryParse(withScheme);
    if (uri == null || uri.host.isEmpty) return null;
    return uri;
  }

  static GithubLinkInfo? parse(String value) {
    final Uri? uri = parseUri(value);
    if (uri == null) return null;
    final String host = uri.host.toLowerCase();
    final List<String> segments = uri.pathSegments
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);

    if (host == 'github.com' || host == 'www.github.com') {
      return _parseGithubCom(uri, segments);
    }
    if (host == 'raw.githubusercontent.com') {
      if (segments.length < 4) return null;
      return GithubLinkInfo(
        uri: uri,
        kind: GithubLinkKind.raw,
        owner: segments[0],
        repo: segments[1],
        branch: segments[2],
        filePath: segments.sublist(3).join('/'),
        fileName: segments.last,
      );
    }
    if (host == 'codeload.github.com') {
      if (segments.length < 4) return null;
      final String? tag = segments.length >= 6 ? segments[5] : null;
      return GithubLinkInfo(
        uri: uri,
        kind: GithubLinkKind.archive,
        owner: segments[0],
        repo: segments[1],
        tag: tag,
        fileName: _archiveName(segments[1], tag, uri.path),
      );
    }
    if (host.endsWith('githubusercontent.com')) {
      final String name = segments.isEmpty ? 'download.bin' : segments.last;
      return GithubLinkInfo(
        uri: uri,
        kind: GithubLinkKind.other,
        fileName: name,
      );
    }
    return null;
  }

  static GithubLinkInfo? _parseGithubCom(Uri uri, List<String> segments) {
    if (segments.length == 1) {
      // github.com/owner
      return GithubLinkInfo(
        uri: uri,
        kind: GithubLinkKind.other,
        owner: segments[0],
        fileName: '${segments[0]}',
      );
    }
    if (segments.length < 2) return null;
    final String owner = segments[0];
    final String repo = segments[1];

    if (segments.length >= 5 && segments[2] == 'releases') {
      if (segments[3] == 'download') {
        final String tag = segments[4];
        final String? fileName = segments.length > 5 ? segments.last : null;
        return GithubLinkInfo(
          uri: uri,
          kind: GithubLinkKind.releaseAsset,
          owner: owner,
          repo: repo,
          tag: tag,
          filePath: segments.length > 5 ? segments.sublist(5).join('/') : null,
          fileName: fileName,
        );
      }
      if (segments[3] == 'tag' && segments.length >= 5) {
        return GithubLinkInfo(
          uri: uri,
          kind: GithubLinkKind.releasePage,
          owner: owner,
          repo: repo,
          tag: segments[4],
        );
      }
      return GithubLinkInfo(
        uri: uri,
        kind: GithubLinkKind.releasePage,
        owner: owner,
        repo: repo,
      );
    }

    if (segments.length >= 3 && segments[2] == 'archive') {
      String? tag;
      String? branch;
      final int refsIndex = segments.indexOf('refs');
      if (refsIndex >= 0 && segments.length > refsIndex + 2) {
        final String refType = segments[refsIndex + 1];
        final String refValue = segments[refsIndex + 2];
        if (refType == 'tags') {
          tag = _stripExtension(refValue);
        } else if (refType == 'heads') {
          branch = _stripExtension(refValue);
        }
      } else if (segments.length >= 4) {
        branch = _stripExtension(segments[3]);
      }
      return GithubLinkInfo(
        uri: uri,
        kind: GithubLinkKind.archive,
        owner: owner,
        repo: repo,
        tag: tag,
        branch: branch,
        fileName: _archiveName(repo, tag ?? branch, uri.path),
      );
    }

    if (segments.length >= 4 && segments[2] == 'raw') {
      return GithubLinkInfo(
        uri: uri,
        kind: GithubLinkKind.raw,
        owner: owner,
        repo: repo,
        branch: segments[3],
        filePath: segments.length > 4 ? segments.sublist(4).join('/') : null,
        fileName: segments.last,
      );
    }

    if (segments.length >= 4 && segments[2] == 'blob') {
      return GithubLinkInfo(
        uri: uri,
        kind: GithubLinkKind.blob,
        owner: owner,
        repo: repo,
        branch: segments[3],
        filePath: segments.length > 4 ? segments.sublist(4).join('/') : null,
        fileName: segments.last,
      );
    }

    if (segments.length == 2) {
      return GithubLinkInfo(
        uri: uri,
        kind: GithubLinkKind.repository,
        owner: owner,
        repo: repo,
        fileName: repo,
      );
    }

    return GithubLinkInfo(
      uri: uri,
      kind: GithubLinkKind.other,
      owner: owner,
      repo: repo,
      fileName: segments.last,
    );
  }

  static String _stripExtension(String value) {
    return value
        .replaceAll(RegExp(r'\.(zip|tar\.gz|tgz|tar)$'), '')
        .replaceAll(RegExp(r'\.tar$'), '');
  }

  static String _archiveName(String repo, String? ref, String path) {
    final String ext = path.contains('.tar.gz')
        ? 'tar.gz'
        : (path.contains('.tgz') ? 'tgz' : 'zip');
    return ref == null ? '$repo.$ext' : '$repo-$ref.$ext';
  }

  /// 把原始链接改写为镜像链接。
  static String applyMirror(String originalUrl, String prefix) {
    if (prefix.isEmpty) return originalUrl;
    final String base = prefix.endsWith('/') ? prefix : '$prefix/';
    if (originalUrl.startsWith(base)) return originalUrl;
    return '$base$originalUrl';
  }

  /// 从 GitHub 页面链接推导出可下载的原始资源链接。
  ///
  /// - `/blob/<ref>/<path>` → `raw.githubusercontent.com/...`
  /// - release 页面无法静态推导资源，返回 null 由 UI 提示。
  static String? toRawDownloadUrl(GithubLinkInfo info) {
    if (info.kind == GithubLinkKind.blob &&
        info.owner != null &&
        info.repo != null &&
        info.branch != null &&
        info.filePath != null) {
      return Uri.https(
        'raw.githubusercontent.com',
        '/${info.owner}/${info.repo}/${info.branch}/${info.filePath}',
      ).toString();
    }
    if (info.isDownloadable) return info.uri.toString();
    return null;
  }

  /// 由 GitHub API 的浏览器下载地址转换为 API 资源地址。
  static String? assetApiUrl(String owner, String repo, String tag) {
    return 'https://api.github.com/repos/$owner/$repo/releases/tags/$tag';
  }
}
