import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/data/models/download_source.dart';
import 'package:github_boost_downloader/data/models/download_task.dart';

DownloadTask _task({
  required int totalBytes,
  required List<DownloadSegment> segments,
}) {
  final DateTime now = DateTime(2026, 1, 1);
  return DownloadTask(
    id: 't1',
    fileName: 'app.apk',
    source: const DownloadSource(
      originalUrl: 'https://github.com/o/r/raw/a',
      kind: DownloadSourceKind.raw,
    ),
    createdAt: now,
    updatedAt: now,
    totalBytes: totalBytes,
    segments: segments,
  );
}

void main() {
  test('dataComplete 需所有分段都写入预期长度', () {
    final DownloadTask full = _task(
      totalBytes: 30,
      segments: <DownloadSegment>[
        DownloadSegment(index: 0, start: 0, end: 9, downloaded: 10),
        DownloadSegment(index: 1, start: 10, end: 19, downloaded: 10),
        DownloadSegment(index: 2, start: 20, end: 29, downloaded: 10),
      ],
    );
    expect(full.dataComplete, isTrue);

    final DownloadTask partial = _task(
      totalBytes: 30,
      segments: <DownloadSegment>[
        DownloadSegment(index: 0, start: 0, end: 9, downloaded: 10),
        DownloadSegment(index: 1, start: 10, end: 19, downloaded: 6),
        DownloadSegment(index: 2, start: 20, end: 29, downloaded: 10),
      ],
    );
    expect(partial.dataComplete, isFalse);
  });

  test('dataComplete 对未知大小只依赖分段状态', () {
    final DownloadTask unknown = _task(
      totalBytes: 0,
      segments: <DownloadSegment>[
        DownloadSegment(
          index: 0,
          start: 0,
          end: -1,
          downloaded: 128,
          status: SegmentStatus.done,
        ),
      ],
    );
    expect(unknown.dataComplete, isTrue);

    final DownloadTask running = _task(
      totalBytes: 0,
      segments: <DownloadSegment>[
        DownloadSegment(index: 0, start: 0, end: -1, downloaded: 128),
      ],
    );
    expect(running.dataComplete, isFalse);
    expect(_task(totalBytes: 0, segments: const <DownloadSegment>[]).dataComplete,
        isFalse);
  });

  test('归档与更新信息随任务 JSON 往返', () {
    final DownloadTask task = _task(
      totalBytes: 10,
      segments: <DownloadSegment>[
        DownloadSegment(index: 0, start: 0, end: 9, downloaded: 10),
      ],
    );
    task.archived = true;
    task.updateAvailable = true;
    task.latestTag = 'v2.0.0';
    task.latestUrl = 'https://github.com/o/r/releases/download/v2.0.0/app.apk';
    task.latestFileName = 'app-2.0.0.apk';
    task.updateCheckedAt = DateTime(2026, 2, 1);

    final DownloadTask restored = DownloadTask.fromJson(task.toJson());
    expect(restored.archived, isTrue);
    expect(restored.updateAvailable, isTrue);
    expect(restored.latestTag, 'v2.0.0');
    expect(restored.latestFileName, 'app-2.0.0.apk');
    expect(restored.updateCheckedAt, DateTime(2026, 2, 1));
  });

  test('归档任务不参与更新检查', () {
    final DownloadTask task = DownloadTask(
      id: 't2',
      fileName: 'app.apk',
      source: const DownloadSource(
        originalUrl: 'https://github.com/o/r/releases/download/v1/app.apk',
        kind: DownloadSourceKind.releaseAsset,
        owner: 'o',
        repo: 'r',
        tag: 'v1',
      ),
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    expect(task.canCheckUpdate, isTrue);
    task.archived = true;
    expect(task.canCheckUpdate, isFalse);
  });
}
