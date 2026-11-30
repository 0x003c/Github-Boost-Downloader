import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/data/models/download_task.dart';
import 'package:github_boost_downloader/download/segment_planner.dart';

void main() {
  group('SegmentPlanner.plan', () {
    test('splits evenly and covers whole file', () {
      final List<DownloadSegment> segments = SegmentPlanner.plan(
        totalBytes: 1024 * 1024,
        segmentCount: 4,
      );
      expect(segments.length, 4);
      expect(segments.first.start, 0);
      expect(segments.last.end, 1024 * 1024 - 1);
      for (int i = 1; i < segments.length; i++) {
        expect(segments[i].start, segments[i - 1].end + 1);
      }
    });

    test('small file falls back to single segment', () {
      final List<DownloadSegment> segments = SegmentPlanner.plan(
        totalBytes: 1024,
        segmentCount: 8,
      );
      expect(segments.length, 1);
      expect(segments.single.end, 1023);
    });

    test('unknown size uses open ended single segment', () {
      final List<DownloadSegment> segments = SegmentPlanner.plan(
        totalBytes: 0,
        segmentCount: 4,
      );
      expect(segments.length, 1);
      expect(segments.single.end, -1);
      expect(segments.single.isDone, isFalse);
    });

    test('very small per segment is clamped by min segment size', () {
      final List<DownloadSegment> segments = SegmentPlanner.plan(
        totalBytes: 500 * 1024,
        segmentCount: 16,
      );
      expect(segments.length, lessThanOrEqualTo(2));
    });
  });

  group('SegmentPlanner.canResume', () {
    test('same size and etag can resume', () {
      final List<DownloadSegment> segments = SegmentPlanner.plan(
        totalBytes: 2048,
        segmentCount: 1,
      );
      expect(
        SegmentPlanner.canResume(
          segments: segments,
          totalBytes: 2048,
          etag: '"abc"',
          savedEtag: '"abc"',
          lastModified: null,
          savedLastModified: null,
        ),
        isTrue,
      );
    });

    test('changed etag resets', () {
      final List<DownloadSegment> segments = SegmentPlanner.plan(
        totalBytes: 2048,
        segmentCount: 1,
      );
      expect(
        SegmentPlanner.canResume(
          segments: segments,
          totalBytes: 2048,
          etag: '"new"',
          savedEtag: '"old"',
          lastModified: null,
          savedLastModified: null,
        ),
        isFalse,
      );
    });
  });

  test('downloaded total sums segments', () {
    final List<DownloadSegment> segments = <DownloadSegment>[
      DownloadSegment(index: 0, start: 0, end: 99, downloaded: 40),
      DownloadSegment(index: 1, start: 100, end: 199, downloaded: 0),
    ];
    expect(SegmentPlanner.totalDownloaded(segments), 40);
  });
}
