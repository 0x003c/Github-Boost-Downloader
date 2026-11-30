import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/data/models/download_source.dart';
import 'package:github_boost_downloader/data/models/download_task.dart';
import 'package:github_boost_downloader/services/github_api_service.dart';
import 'package:github_boost_downloader/services/update_checker.dart';

/// 用固定数据替换真实 API，避免测试依赖网络与限流。
class _FakeApi extends GithubApiService {
  _FakeApi(this.release)
      : super(
          readProxy: () => throw UnimplementedError(),
          readToken: () => null,
          readTimeout: () => const Duration(seconds: 1),
        );

  final GithubReleaseInfo? release;

  @override
  Future<GithubReleaseInfo?> latestRelease(
    String owner,
    String repo, {
    bool force = false,
  }) async {
    return release;
  }
}

DownloadTask _task({String? fileName = 'app.apk', String tag = 'v1.0.0'}) {
  final DateTime now = DateTime(2026, 1, 1);
  return DownloadTask(
    id: 'id',
    fileName: fileName ?? 'app.apk',
    source: DownloadSource(
      originalUrl: 'https://github.com/o/r/releases/download/$tag/$fileName',
      kind: DownloadSourceKind.releaseAsset,
      owner: 'o',
      repo: 'r',
      tag: tag,
      fileName: fileName,
    ),
    createdAt: now,
    updatedAt: now,
    status: DownloadStatus.completed,
  );
}

GithubReleaseInfo _release(String tag, List<String> assetNames) {
  return GithubReleaseInfo(
    tag: tag,
    name: tag,
    publishedAt: DateTime(2026, 3, 1),
    assets: <GithubAsset>[
      for (final String name in assetNames)
        GithubAsset(
          name: name,
          downloadUrl: 'https://github.com/o/r/releases/download/$tag/$name',
          size: 1024,
        ),
    ],
  );
}

void main() {
  test('同名资产直接命中', () async {
    final UpdateChecker checker = UpdateChecker(
      _FakeApi(_release('v2.0.0', <String>['app.apk'])),
    );
    final UpdateCheckResult result = await checker.check(_task());
    expect(result.status, UpdateStatus.updateAvailable);
    expect(result.latestTag, 'v2.0.0');
    expect(result.downloadUrl, contains('/v2.0.0/app.apk'));
  });

  test('最新版本与当前一致时判定已是最新', () async {
    final UpdateChecker checker = UpdateChecker(
      _FakeApi(_release('v1.0.0', <String>['app.apk'])),
    );
    final UpdateCheckResult result = await checker.check(_task());
    expect(result.status, UpdateStatus.latest);
    expect(result.downloadUrl, isNull);
  });

  test('文件名带版本号时按唯一同扩展名资产兜底', () async {
    final UpdateChecker checker = UpdateChecker(
      _FakeApi(
        _release('v2.0.0', <String>['app-2.0.0.apk', 'app-2.0.0.aab']),
      ),
    );
    final UpdateCheckResult result = await checker.check(_task());
    expect(result.status, UpdateStatus.updateAvailable);
    expect(result.fileName, 'app-2.0.0.apk');
    expect(result.downloadUrl, contains('app-2.0.0.apk'));
  });

  test('多个同扩展名资产时不猜测，提示缺少资产', () async {
    final UpdateChecker checker = UpdateChecker(
      _FakeApi(
        _release('v2.0.0', <String>['app-arm64.apk', 'app-x86.apk']),
      ),
    );
    final UpdateCheckResult result = await checker.check(_task());
    expect(result.status, UpdateStatus.updateAvailable);
    expect(result.message, 'assetMissing');
    expect(result.downloadUrl, isNull);
  });

  test('非 release 资产来源不参与更新检查', () async {
    final UpdateChecker checker = UpdateChecker(_FakeApi(null));
    final DownloadTask task = _task();
    task.source = const DownloadSource(
      originalUrl: 'https://github.com/o/r/raw/main/a.txt',
      kind: DownloadSourceKind.raw,
      owner: 'o',
      repo: 'r',
    );
    final UpdateCheckResult result = await checker.check(task);
    expect(result.status, UpdateStatus.unsupported);
  });
}
