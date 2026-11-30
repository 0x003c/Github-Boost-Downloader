import '../data/models/download_task.dart';

/// 分段规划：按文件大小与配置的线程数切分，过小的文件退化为单线程。
class SegmentPlanner {
  SegmentPlanner._();

  static const int minSegmentBytes = 256 * 1024;

  static List<DownloadSegment> plan({
    required int totalBytes,
    required int segmentCount,
  }) {
    if (totalBytes <= 0) {
      return <DownloadSegment>[
        DownloadSegment(index: 0, start: 0, end: -1),
      ];
    }
    int count = segmentCount.clamp(1, 16);
    if (totalBytes < minSegmentBytes * 2) {
      count = 1;
    } else {
      final int affordable = totalBytes ~/ minSegmentBytes;
      if (count > affordable) count = affordable < 1 ? 1 : affordable;
    }
    if (count <= 1) {
      return <DownloadSegment>[
        DownloadSegment(index: 0, start: 0, end: totalBytes - 1),
      ];
    }
    final int chunk = (totalBytes / count).ceil();
    final List<DownloadSegment> segments = <DownloadSegment>[];
    int start = 0;
    int index = 0;
    while (start < totalBytes) {
      final int end = start + chunk - 1 >= totalBytes
          ? totalBytes - 1
          : start + chunk - 1;
      segments.add(
        DownloadSegment(index: index, start: start, end: end),
      );
      index++;
      start = end + 1;
    }
    return segments;
  }

  /// 判断已保存的分段表是否还能复用（大小与校验标识一致）。
  static bool canResume({
    required List<DownloadSegment> segments,
    required int totalBytes,
    required String? etag,
    required String? savedEtag,
    required String? lastModified,
    required String? savedLastModified,
  }) {
    if (segments.isEmpty) return false;
    final int last = segments.last.end;
    if (totalBytes > 0 && last != totalBytes - 1) return false;
    if (savedEtag != null && etag != null && savedEtag != etag) return false;
    if (savedLastModified != null &&
        lastModified != null &&
        savedLastModified != lastModified) {
      return false;
    }
    return true;
  }

  /// 恢复时把已下载字节数换算为分段进度。
  static void reset(List<DownloadSegment> segments) {
    for (final DownloadSegment segment in segments) {
      segment.downloaded = 0;
      segment.status = SegmentStatus.pending;
    }
  }

  static int totalDownloaded(List<DownloadSegment> segments) {
    int total = 0;
    for (final DownloadSegment segment in segments) {
      total += segment.downloaded;
    }
    return total;
  }
}
