import 'download_source.dart';

enum DownloadStatus {
  queued,
  probing,
  downloading,
  paused,
  merging,
  completed,
  failed,
  canceled;

  bool get isActive =>
      this == DownloadStatus.queued ||
      this == DownloadStatus.probing ||
      this == DownloadStatus.downloading ||
      this == DownloadStatus.merging;

  bool get isFinished =>
      this == DownloadStatus.completed ||
      this == DownloadStatus.failed ||
      this == DownloadStatus.canceled;

  static DownloadStatus fromName(String? name) => DownloadStatus.values
      .firstWhere(
        (DownloadStatus value) => value.name == name,
        orElse: () => DownloadStatus.queued,
      );
}

enum SegmentStatus {
  pending,
  running,
  done,
  failed;

  static SegmentStatus fromName(String? name) => SegmentStatus.values
      .firstWhere(
        (SegmentStatus value) => value.name == name,
        orElse: () => SegmentStatus.pending,
      );
}

class DownloadSegment {
  DownloadSegment({
    required this.index,
    required this.start,
    required this.end,
    this.downloaded = 0,
    this.status = SegmentStatus.pending,
  });

  final int index;
  final int start;
  final int end;
  int downloaded;
  SegmentStatus status;

  int get length => end < start ? -1 : end - start + 1;
  bool get isDone => length > 0 && downloaded >= length;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'index': index,
      'start': start,
      'end': end,
      'downloaded': downloaded,
      'status': status.name,
    };
  }

  factory DownloadSegment.fromJson(Map<String, dynamic> json) {
    return DownloadSegment(
      index: (json['index'] as num?)?.toInt() ?? 0,
      start: (json['start'] as num?)?.toInt() ?? 0,
      end: (json['end'] as num?)?.toInt() ?? 0,
      downloaded: (json['downloaded'] as num?)?.toInt() ?? 0,
      status: SegmentStatus.fromName(json['status'] as String?),
    );
  }

  DownloadSegment copy() => DownloadSegment(
    index: index,
    start: start,
    end: end,
    downloaded: downloaded,
    status: status,
  );
}

class DownloadTask {
  DownloadTask({
    required this.id,
    required this.fileName,
    required this.source,
    required this.createdAt,
    required this.updatedAt,
    this.savePath,
    this.mirrorId,
    this.mirrorName,
    this.mirrorUrl,
    this.status = DownloadStatus.queued,
    this.totalBytes = 0,
    this.downloadedBytes = 0,
    this.segments = const <DownloadSegment>[],
    this.etag,
    this.lastModified,
    this.supportsRange = false,
    this.error,
    this.completedAt,
    this.segmentCount = 4,
    this.threadCount = 4,
    this.timeoutSeconds = 10,
    this.maxRetries = 2,
    this.speedLimitKbps = 0,
    this.sha256,
    this.savedUri,
    this.savedLocation,
    this.archived = false,
    this.updateAvailable = false,
    this.latestTag,
    this.latestUrl,
    this.latestFileName,
    this.updateCheckedAt,
  });

  String id;
  String fileName;
  DownloadSource source;
  String? savePath;
  String? mirrorId;
  String? mirrorName;
  String? mirrorUrl;
  DownloadStatus status;
  int totalBytes;
  int downloadedBytes;
  List<DownloadSegment> segments;
  String? etag;
  String? lastModified;
  bool supportsRange;
  String? error;
  DateTime createdAt;
  DateTime updatedAt;
  DateTime? completedAt;

  /// 任务创建时的参数快照，详情页展示。
  int segmentCount;
  int timeoutSeconds;
  int maxRetries;
  int speedLimitKbps;

  /// 同时运行的下载线程（Isolate）上限，不会超过 [segmentCount]。
  int threadCount;

  String? sha256;

  /// Android 上通过 SAF / MediaStore 落盘后的 content:// uri（无内部文件副本时使用）。
  String? savedUri;

  /// 落盘位置的可读描述，例如「下载/GithubBoostDownloader」。
  String? savedLocation;

  /// 归档后不再出现在默认列表，也不参与「检查更新」。
  bool archived;

  /// 最近一次检查发现存在新版本。
  bool updateAvailable;

  /// 检查到的最新版本信息（用于「更新」弹窗直接发起下载）。
  String? latestTag;
  String? latestUrl;
  String? latestFileName;
  DateTime? updateCheckedAt;

  /// 是否可以检查更新：需要仓库信息，且不是归档 / 未完成的任务。
  bool get canCheckUpdate =>
      source.canCheckUpdate && source.owner != null && !archived;

  bool get isArchived => archived;

  double get progress {
    if (totalBytes <= 0) return 0;
    return (downloadedBytes / totalBytes).clamp(0, 1);
  }

  int get remainingBytes {
    final int value = totalBytes - downloadedBytes;
    return value < 0 ? 0 : value;
  }

  /// 所有分段是否都已写到预期长度（或已知总大小全部到齐）。
  ///
  /// 用于容忍「数据其实已完整、只是收尾请求失败」的情况。
  bool get dataComplete {
    if (segments.isEmpty) return false;
    int received = 0;
    for (final DownloadSegment segment in segments) {
      final int length = segment.length;
      if (length <= 0) {
        if (segment.status != SegmentStatus.done && totalBytes <= 0) {
          return false;
        }
        received += segment.downloaded;
        continue;
      }
      if (segment.downloaded < length) return false;
      received += segment.downloaded;
    }
    if (totalBytes > 0 && received < totalBytes) return false;
    return true;
  }

  bool get isPaused => status == DownloadStatus.paused;
  bool get isCompleted => status == DownloadStatus.completed;
  bool get isActive => status.isActive;
  bool get isFinished => status.isFinished;

  DownloadTask copyWith({
    String? fileName,
    DownloadSource? source,
    String? savePath,
    String? mirrorId,
    String? mirrorName,
    String? mirrorUrl,
    DownloadStatus? status,
    int? totalBytes,
    int? downloadedBytes,
    List<DownloadSegment>? segments,
    String? etag,
    String? lastModified,
    bool? supportsRange,
    String? error,
    bool clearError = false,
    DateTime? completedAt,
    int? segmentCount,
    int? threadCount,
    int? timeoutSeconds,
    int? maxRetries,
    String? sha256,
    String? savedUri,
    String? savedLocation,
    bool? archived,
    bool? updateAvailable,
  }) {
    return DownloadTask(
      id: id,
      fileName: fileName ?? this.fileName,
      source: source ?? this.source,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      savePath: savePath ?? this.savePath,
      mirrorId: mirrorId ?? this.mirrorId,
      mirrorName: mirrorName ?? this.mirrorName,
      mirrorUrl: mirrorUrl ?? this.mirrorUrl,
      status: status ?? this.status,
      totalBytes: totalBytes ?? this.totalBytes,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      segments: segments ?? this.segments,
      etag: etag ?? this.etag,
      lastModified: lastModified ?? this.lastModified,
      supportsRange: supportsRange ?? this.supportsRange,
      error: clearError ? null : (error ?? this.error),
      completedAt: completedAt ?? this.completedAt,
      segmentCount: segmentCount ?? this.segmentCount,
      threadCount: threadCount ?? this.threadCount,
      timeoutSeconds: timeoutSeconds ?? this.timeoutSeconds,
      maxRetries: maxRetries ?? this.maxRetries,
      speedLimitKbps: speedLimitKbps,
      sha256: sha256 ?? this.sha256,
      savedUri: savedUri ?? this.savedUri,
      savedLocation: savedLocation ?? this.savedLocation,
      archived: archived ?? this.archived,
      updateAvailable: updateAvailable ?? this.updateAvailable,
      latestTag: latestTag,
      latestUrl: latestUrl,
      latestFileName: latestFileName,
      updateCheckedAt: updateCheckedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'fileName': fileName,
      'source': source.toJson(),
      'savePath': savePath,
      'mirrorId': mirrorId,
      'mirrorName': mirrorName,
      'mirrorUrl': mirrorUrl,
      'status': status.name,
      'totalBytes': totalBytes,
      'downloadedBytes': downloadedBytes,
      'segments': segments.map((DownloadSegment s) => s.toJson()).toList(),
      'etag': etag,
      'lastModified': lastModified,
      'supportsRange': supportsRange,
      'error': error,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'segmentCount': segmentCount,
      'threadCount': threadCount,
      'timeoutSeconds': timeoutSeconds,
      'maxRetries': maxRetries,
      'speedLimitKbps': speedLimitKbps,
      'sha256': sha256,
      'savedUri': savedUri,
      'savedLocation': savedLocation,
      'archived': archived,
      'updateAvailable': updateAvailable,
      'latestTag': latestTag,
      'latestUrl': latestUrl,
      'latestFileName': latestFileName,
      'updateCheckedAt': updateCheckedAt?.toIso8601String(),
    };
  }

  factory DownloadTask.fromJson(Map<String, dynamic> json) {
    return DownloadTask(
      id: (json['id'] as String?) ?? '',
      fileName: (json['fileName'] as String?) ?? 'download.bin',
      source: DownloadSource.fromJson(
        (json['source'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{},
      ),
      savePath: json['savePath'] as String?,
      mirrorId: json['mirrorId'] as String?,
      mirrorName: json['mirrorName'] as String?,
      mirrorUrl: json['mirrorUrl'] as String?,
      status: DownloadStatus.fromName(json['status'] as String?),
      totalBytes: (json['totalBytes'] as num?)?.toInt() ?? 0,
      downloadedBytes: (json['downloadedBytes'] as num?)?.toInt() ?? 0,
      segments: ((json['segments'] as List?) ?? <dynamic>[])
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (Map<dynamic, dynamic> item) =>
                DownloadSegment.fromJson(item.cast<String, dynamic>()),
          )
          .toList(),
      etag: json['etag'] as String?,
      lastModified: json['lastModified'] as String?,
      supportsRange: (json['supportsRange'] as bool?) ?? false,
      error: json['error'] as String?,
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
      completedAt: json['completedAt'] is String
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
      segmentCount: (json['segmentCount'] as num?)?.toInt() ?? 4,
      threadCount: (json['threadCount'] as num?)?.toInt() ??
          ((json['segmentCount'] as num?)?.toInt() ?? 4),
      timeoutSeconds: (json['timeoutSeconds'] as num?)?.toInt() ?? 10,
      maxRetries: (json['maxRetries'] as num?)?.toInt() ?? 2,
      speedLimitKbps: (json['speedLimitKbps'] as num?)?.toInt() ?? 0,
      sha256: json['sha256'] as String?,
      savedUri: json['savedUri'] as String?,
      savedLocation: json['savedLocation'] as String?,
      archived: (json['archived'] as bool?) ?? false,
      updateAvailable: (json['updateAvailable'] as bool?) ?? false,
      latestTag: json['latestTag'] as String?,
      latestUrl: json['latestUrl'] as String?,
      latestFileName: json['latestFileName'] as String?,
      updateCheckedAt: json['updateCheckedAt'] is String
          ? DateTime.tryParse(json['updateCheckedAt'] as String)
          : null,
    );
  }
}

/// 不可变的 UI 快照，避免列表直接持有可变对象导致脏读。
class DownloadTaskView {
  const DownloadTaskView({
    required this.task,
    this.speedBytesPerSecond = 0,
  });

  final DownloadTask task;
  final int speedBytesPerSecond;

  String get id => task.id;
}
