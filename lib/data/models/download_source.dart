import '../../core/utils/url_utils.dart';

/// 下载来源类型，决定“检查更新”的比对策略。
enum DownloadSourceKind {
  releaseAsset,
  archive,
  raw,
  direct,
}

/// 记录下载来源，用于检查更新与展示。
class DownloadSource {
  const DownloadSource({
    required this.originalUrl,
    required this.kind,
    this.owner,
    this.repo,
    this.tag,
    this.branch,
    this.fileName,
  });

  final String originalUrl;
  final DownloadSourceKind kind;
  final String? owner;
  final String? repo;
  final String? tag;
  final String? branch;
  final String? fileName;

  String? get repositorySlug =>
      (owner == null || repo == null) ? null : '$owner/$repo';

  bool get canCheckUpdate =>
      kind == DownloadSourceKind.releaseAsset &&
      owner != null &&
      repo != null &&
      tag != null;

  DownloadSource copyWith({
    String? originalUrl,
    String? tag,
    String? fileName,
  }) {
    return DownloadSource(
      originalUrl: originalUrl ?? this.originalUrl,
      kind: kind,
      owner: owner,
      repo: repo,
      tag: tag ?? this.tag,
      branch: branch,
      fileName: fileName ?? this.fileName,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'originalUrl': originalUrl,
      'kind': kind.name,
      'owner': owner,
      'repo': repo,
      'tag': tag,
      'branch': branch,
      'fileName': fileName,
    };
  }

  factory DownloadSource.fromJson(Map<String, dynamic> json) {
    return DownloadSource(
      originalUrl: (json['originalUrl'] as String?) ?? '',
      kind: DownloadSourceKind.values.firstWhere(
        (DownloadSourceKind kind) => kind.name == json['kind'],
        orElse: () => DownloadSourceKind.direct,
      ),
      owner: json['owner'] as String?,
      repo: json['repo'] as String?,
      tag: json['tag'] as String?,
      branch: json['branch'] as String?,
      fileName: json['fileName'] as String?,
    );
  }

  factory DownloadSource.fromGithubLink(GithubLinkInfo info) {
    DownloadSourceKind kind;
    switch (info.kind) {
      case GithubLinkKind.releaseAsset:
        kind = DownloadSourceKind.releaseAsset;
        break;
      case GithubLinkKind.archive:
        kind = DownloadSourceKind.archive;
        break;
      case GithubLinkKind.raw:
        kind = DownloadSourceKind.raw;
        break;
      default:
        kind = DownloadSourceKind.direct;
    }
    return DownloadSource(
      originalUrl: info.originalUrl,
      kind: kind,
      owner: info.owner,
      repo: info.repo,
      tag: info.tag,
      branch: info.branch,
      fileName: info.fileName,
    );
  }
}
