import '../data/models/download_source.dart';
import '../data/models/download_task.dart';
import 'github_api_service.dart';

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.status,
    this.latestTag,
    this.downloadUrl,
    this.fileName,
    this.message,
  });

  final UpdateStatus status;
  final String? latestTag;
  final String? downloadUrl;
  final String? fileName;
  final String? message;

  bool get hasUpdate => status == UpdateStatus.updateAvailable;
}

enum UpdateStatus { updateAvailable, latest, unsupported, failed }

class UpdateChecker {
  UpdateChecker(this._api);

  final GithubApiService _api;

  Future<UpdateCheckResult> check(DownloadTask task) async {
    final DownloadSource source = task.source;
    if (!source.canCheckUpdate || source.owner == null || source.repo == null) {
      return const UpdateCheckResult(status: UpdateStatus.unsupported);
    }
    final GithubReleaseInfo? release = await _api.latestRelease(
      source.owner!,
      source.repo!,
      force: true,
    );
    if (release == null) {
      return const UpdateCheckResult(status: UpdateStatus.failed);
    }
    if (release.tag == source.tag) {
      return UpdateCheckResult(
        status: UpdateStatus.latest,
        latestTag: release.tag,
      );
    }
    final GithubAsset? asset =
        release.assetByName(source.fileName) ??
        _fallbackAsset(release, source.fileName);
    if (asset == null) {
      return UpdateCheckResult(
        status: UpdateStatus.updateAvailable,
        latestTag: release.tag,
        message: 'assetMissing',
      );
    }
    return UpdateCheckResult(
      status: UpdateStatus.updateAvailable,
      latestTag: release.tag,
      downloadUrl: asset.downloadUrl,
      fileName: asset.name,
    );
  }

  /// 同名资产不存在时的兜底：新版本换了文件名（例如带了版本号）也能更新。
  ///
  /// 只接受「唯一候选」——同扩展名只有一个资产，或整个 release 只有一个资产，
  /// 避免在多个平台包之间猜错。
  GithubAsset? _fallbackAsset(GithubReleaseInfo release, String? fileName) {
    final List<GithubAsset> assets = release.assets
        .where((GithubAsset asset) => asset.downloadUrl.isNotEmpty)
        .toList();
    if (assets.isEmpty) return null;
    final String extension = _extensionOf(fileName);
    if (extension.isNotEmpty) {
      final List<GithubAsset> sameExtension = assets
          .where(
            (GithubAsset asset) =>
                _extensionOf(asset.name) == extension,
          )
          .toList();
      if (sameExtension.length == 1) return sameExtension.first;
    }
    return assets.length == 1 ? assets.first : null;
  }

  String _extensionOf(String? name) {
    if (name == null) return '';
    final int dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return '';
    return name.substring(dot).toLowerCase();
  }
}
