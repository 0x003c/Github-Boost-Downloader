import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/core/utils/file_types.dart';
import 'package:github_boost_downloader/data/models/download_source.dart';
import 'package:github_boost_downloader/data/models/download_task.dart';

void main() {
  test('sanitizeFileName strips path traversal and reserved chars', () {
    expect(sanitizeFileName('../../etc/passwd'), '.._.._etc_passwd');
    expect(sanitizeFileName('a:b*c?.zip'), 'a_b_c_.zip');
    expect(sanitizeFileName('  spaced   name.apk '), 'spaced name.apk');
  });

  test('sanitizeFileName replaces empty results', () {
    final String name = sanitizeFileName('   ');
    expect(name, startsWith('download-'));
    expect(name, endsWith('.bin'));
  });

  test('sanitizeFileName truncates over long names', () {
    final String name = sanitizeFileName('a' * 400);
    expect(name.length, 180);
  });

  test('mime type follows extension', () {
    expect(mimeTypeForFileName('app.apk'), 'application/vnd.android.package-archive');
    expect(mimeTypeForFileName('repo.zip'), 'application/zip');
    expect(mimeTypeForFileName('notes.md'), 'text/plain');
    expect(mimeTypeForFileName('unknown.xyz'), 'application/octet-stream');
  });

  test('every branch maps to the expected mime type', () {
    expect(mimeTypeForFileName('notes.txt'), 'text/plain');
    expect(mimeTypeForFileName('data.json'), 'application/json');
    expect(mimeTypeForFileName('image.png'), 'image/png');
    expect(mimeTypeForFileName('video.mp4'), 'video/mp4');
    expect(mimeTypeForFileName('setup.exe'), 'application/vnd.microsoft.portable-executable');
    expect(mimeTypeForFileName('no-extension'), 'application/octet-stream');
  });

  test('only .apk files get the install entry', () {
    expect(isApkFileName('app.apk'), isTrue);
    expect(isApkFileName('APP.APK'), isTrue);
    expect(isApkFileName('release-1.2.3.apk'), isTrue);
    expect(isApkFileName('app.apk.zip'), isFalse);
    expect(isApkFileName('apk'), isFalse);
    expect(isApkFileName('README'), isFalse);
  });

  test('task json keeps thread, segment and saved location', () {
    final DownloadTask task = DownloadTask(
      id: '1',
      fileName: 'app.apk',
      source: const DownloadSource(
        originalUrl: 'https://github.com/o/r/releases/download/v1/app.apk',
        kind: DownloadSourceKind.releaseAsset,
      ),
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      segmentCount: 8,
      threadCount: 4,
      savedUri: 'content://downloads/1',
      savedLocation: 'Download/GithubBoostDownloader/app.apk',
    );
    final DownloadTask restored = DownloadTask.fromJson(task.toJson());
    expect(restored.segmentCount, 8);
    expect(restored.threadCount, 4);
    expect(restored.savedUri, 'content://downloads/1');
    expect(restored.savedLocation, 'Download/GithubBoostDownloader/app.apk');
  });

  test('legacy task json derives threadCount from segments', () {
    final DownloadTask restored = DownloadTask.fromJson(<String, dynamic>{
      'id': '2',
      'fileName': 'a.bin',
      'source': <String, dynamic>{
        'originalUrl': 'https://raw.githubusercontent.com/o/r/main/a.bin',
      },
      'segmentCount': 5,
    });
    expect(restored.threadCount, 5);
  });
}
