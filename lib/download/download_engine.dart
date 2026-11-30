import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import '../core/net/http_client.dart';
import '../core/net/http_response.dart';
import '../core/net/raw_link.dart';
import '../core/utils/file_types.dart';
import '../core/utils/logger.dart';
import '../data/models/app_settings.dart';
import '../data/models/download_task.dart';
import '../data/models/mirror.dart';
import '../data/repositories/task_repository.dart';
import '../platform/app_links.dart';
import '../services/mirror_service.dart';
import 'segment_planner.dart';
import 'segment_worker.dart';

class _Metadata {
  const _Metadata({
    required this.totalBytes,
    required this.supportsRange,
    this.etag,
    this.lastModified,
  });

  final int? totalBytes;
  final bool supportsRange;
  final String? etag;
  final String? lastModified;
}

class _Target {
  const _Target({required this.url, required this.name, this.mirror});

  final String url;
  final String name;
  final Mirror? mirror;
}

/// 合并后的落盘结果：系统目录写成功时只有 uri/location，退化时保留本地路径。
class _PublishResult {
  const _PublishResult({this.path, this.uri, this.location});

  final String? path;
  final String? uri;
  final String? location;
}

class _Session {
  _Session(this.task);

  final DownloadTask task;
  final Map<int, SendPort> ports = <int, SendPort>{};
  final List<Isolate> isolates = <Isolate>[];
  bool paused = false;
  bool canceled = false;
  String? failure;
  DateTime lastNotify = DateTime.fromMillisecondsSinceEpoch(0);
}

/// 下载引擎：队列调度、分段并行、重试、镜像故障转移与合并落盘。
class DownloadEngine {
  DownloadEngine({
    required this.taskRepository,
    required this.mirrorService,
    required this.readSettings,
    required this.onChanged,
  });

  final TaskRepository taskRepository;
  final MirrorService mirrorService;
  final AppSettings Function() readSettings;
  final void Function() onChanged;

  final Map<String, _Session> _sessions = <String, _Session>{};
  final List<String> _queue = <String>[];
  int _active = 0;
  bool _disposed = false;
  Future<void> _saveChain = Future<void>.value();

  bool isRunning(String id) => _sessions.containsKey(id);

  List<String> get runningIds => _sessions.keys.toList(growable: false);

  void enqueue(DownloadTask task) {
    if (_disposed) return;
    if (_sessions.containsKey(task.id) || _queue.contains(task.id)) return;
    task.status = DownloadStatus.queued;
    task.error = null;
    _persist();
    onChanged();
    _queue.add(task.id);
    _pump();
  }

  void _pump() {
    if (_disposed) return;
    final AppSettings settings = readSettings();
    while (_active < settings.downloadConcurrency && _queue.isNotEmpty) {
      final String id = _queue.removeAt(0);
      final DownloadTask? task = taskRepository.byId(id);
      if (task == null) continue;
      _active++;
      unawaited(
        _run(task).whenComplete(() {
          _active--;
          _pump();
        }),
      );
    }
  }

  Future<void> _run(DownloadTask task) async {
    final _Session session = _Session(task);
    _sessions[task.id] = session;
    final AppSettings settings = readSettings();
    task.segmentCount = settings.threadCount;
    task.timeoutSeconds = settings.timeoutSeconds;
    task.maxRetries = settings.maxRetries;
    task.speedLimitKbps = settings.speedLimitKbps;

    try {
      final List<_Target> targets = _targets(task, settings);
      if (targets.isEmpty) {
        throw NetworkException('没有可用的下载地址');
      }

      Object? lastError;
      for (final _Target target in targets) {
        if (session.canceled || session.paused || _disposed) return;
        try {
          await _prepare(session, target, settings);
          if (session.canceled || session.paused) return;
          await _downloadSegments(session, settings);
          if (session.canceled || session.paused) {
            // 暂停恰好发生在分段全部下载完成之后时，数据其实已完整，
            // 直接进入合并，避免任务永远停在「已暂停 100%」、恢复后又要重下。
            if (session.canceled || !task.dataComplete) {
              _reflectPausedOrCanceled(session);
              return;
            }
            log.info('分段数据已完整，忽略暂停状态直接合并: ${task.fileName}');
          }
          if (session.failure != null) {
            // 数据其实已经完整（例如最后一个分段的收尾请求超时），
            // 不应因为收尾错误丢弃已完成的内容，直接进入合并。
            if (task.dataComplete) {
              log.info(
                '分段数据已完整，忽略收尾错误: ${session.failure}',
              );
              session.failure = null;
            } else {
              throw NetworkException(session.failure!);
            }
          }
          await _merge(session, settings);
          return;
        } catch (error) {
          if (session.canceled || session.paused) {
            _reflectPausedOrCanceled(session);
            return;
          }
          lastError = error;
          task.error = _describeError(error);
          log.warn('镜像 ${target.name} 下载失败: $error');
          onChanged();
        }
      }

      task.status = DownloadStatus.failed;
      task.error = _describeError(lastError ?? '未知错误');
      log.error('任务 ${task.fileName} 下载失败: ${task.error}');
    } catch (error) {
      if (!session.canceled && !session.paused) {
        task.status = DownloadStatus.failed;
        task.error = _describeError(error);
        log.error('任务 ${task.fileName} 异常: $error');
      }
    } finally {
      for (final Isolate isolate in session.isolates) {
        isolate.kill(priority: Isolate.immediate);
      }
      session.isolates.clear();
      session.ports.clear();
      _sessions.remove(task.id);
      _persist();
      onChanged();
    }
  }

  void _reflectPausedOrCanceled(_Session session) {
    session.task.status = session.canceled
        ? DownloadStatus.canceled
        : DownloadStatus.paused;
  }

  List<_Target> _targets(DownloadTask task, AppSettings settings) {
    final List<_Target> targets = <_Target>[];
    if (settings.useMirrorByDefault) {
      for (final Mirror mirror in mirrorService.rankedEnabled()) {
        targets.add(
          _Target(
            url: mirrorService.urlFor(mirror, task.source.originalUrl),
            name: mirror.name,
            mirror: mirror,
          ),
        );
      }
    }
    targets.add(
      _Target(url: task.source.originalUrl, name: 'direct'),
    );
    if (!settings.useMirrorByDefault) {
      final _Target direct = targets.removeLast();
      targets.insert(0, direct);
    }
    return targets;
  }

  Future<_Metadata> _probe(String url, AppSettings settings) async {
    final BoostHttpClient client = BoostHttpClient(
      proxy: settings.proxy,
      timeout: settings.timeout,
    );
    final HttpAttempt attempt = await client.send(
      Uri.parse(url),
      headers: <String, String>{'Range': 'bytes=0-0'},
    );
    final HttpResponseHead head = attempt.head;
    try {
      if (head.statusCode == 416) {
        // 文件为空或服务器拒绝 Range
        return _Metadata(
          totalBytes: 0,
          supportsRange: false,
          etag: head.etag,
          lastModified: head.lastModified,
        );
      }
      if (!head.isSuccess) {
        throw NetworkException(
          '镜像返回 HTTP ${head.statusCode}',
          statusCode: head.statusCode,
          retryable: head.statusCode >= 500 || head.statusCode == 403,
        );
      }
      int? total;
      bool supportsRange = false;
      if (head.statusCode == 206) {
        final String? range = head['content-range'];
        final RegExpMatch? match = RegExp(r'/(\d+)\s*$').firstMatch(range ?? '');
        if (match != null) {
          total = int.tryParse(match.group(1)!);
          supportsRange = total != null && total > 0;
        }
      } else {
        // 服务器忽略了 Range 请求：无法分段，只能单线程顺序下载。
        total = head.contentLength;
        supportsRange = false;
      }
      if (total != null && total <= 0) {
        total = null;
      }
      return _Metadata(
        totalBytes: total,
        supportsRange: supportsRange,
        etag: head.etag,
        lastModified: head.lastModified,
      );
    } finally {
      attempt.abort();
    }
  }

  Future<void> _prepare(
    _Session session,
    _Target target,
    AppSettings settings,
  ) async {
    final DownloadTask task = session.task;
    task.status = DownloadStatus.probing;
    task.mirrorId = target.mirror?.id;
    task.mirrorName = target.name;
    task.mirrorUrl = target.url;
    task.error = null;
    onChanged();
    await _persistNow();

    final _Metadata meta = await _probe(target.url, settings);
    final int? savedTotal = task.totalBytes > 0 ? task.totalBytes : null;
    final String? savedEtag = task.etag;
    final String? savedLastModified = task.lastModified;

    final int totalBytes = meta.totalBytes ?? 0;
    final bool canResume =
        savedTotal != null &&
        savedTotal == totalBytes &&
        meta.supportsRange &&
        task.segments.isNotEmpty &&
        SegmentPlanner.canResume(
          segments: task.segments,
          totalBytes: totalBytes,
          etag: meta.etag,
          savedEtag: savedEtag,
          lastModified: meta.lastModified,
          savedLastModified: savedLastModified,
        );

    task.totalBytes = totalBytes;
    task.supportsRange = meta.supportsRange;
    task.etag = meta.etag;
    task.lastModified = meta.lastModified;

    if (canResume) {
      await taskRepository.reconcile(task);
      log.info('断点续传 ${task.fileName}: ${task.downloadedBytes}/$totalBytes');
    } else {
      await taskRepository.clearParts(task.id);
      task.downloadedBytes = 0;
      task.segments = meta.supportsRange
          ? SegmentPlanner.plan(
              totalBytes: totalBytes,
              segmentCount: settings.threadCount,
            )
          : <DownloadSegment>[
              DownloadSegment(
                index: 0,
                start: 0,
                end: totalBytes > 0 ? totalBytes - 1 : -1,
              ),
            ];
      log.info(
        '规划分段 ${task.fileName}: ${task.segments.length} 段 / '
        '${totalBytes > 0 ? '$totalBytes 字节' : '未知大小'}',
      );
    }
    onChanged();
    await _persistNow();
  }

  Future<void> _downloadSegments(
    _Session session,
    AppSettings settings,
  ) async {
    final DownloadTask task = session.task;
    task.status = DownloadStatus.downloading;
    onChanged();
    await taskRepository.ensurePartsDirectory(task.id);

    final List<DownloadSegment> pending = task.segments
        .where((DownloadSegment segment) => !segment.isDone)
        .toList();
    if (pending.isEmpty) {
      if (task.totalBytes <= 0) {
        task.downloadedBytes = SegmentPlanner.totalDownloaded(task.segments);
        task.totalBytes = task.downloadedBytes;
      }
      return;
    }

    final ReceivePort receivePort = ReceivePort();
    final Completer<void> completer = Completer<void>();
    final Map<int, _SegmentRun> runs = <int, _SegmentRun>{};
    for (final DownloadSegment segment in pending) {
      runs[segment.index] = _SegmentRun();
    }

    int aggregated = SegmentPlanner.totalDownloaded(task.segments);

    // 线程数小于分段数时按队列补位，避免同时开满所有 Isolate。
    final List<DownloadSegment> queue = List<DownloadSegment>.from(pending);
    final int workerLimit = task.threadCount.clamp(1, pending.length);
    int running = 0;

    void checkDone() {
      if (completer.isCompleted) return;
      if (runs.values.every((_SegmentRun run) => run.finished)) {
        completer.complete();
      }
    }

    // pump 与 finishRun 相互调用，先声明再赋值。
    late final void Function() pump;
    late final void Function(int) finishRun;

    pump = () {
      if (session.canceled || session.paused || completer.isCompleted) return;
      while (running < workerLimit && queue.isNotEmpty) {
        final DownloadSegment segment = queue.removeAt(0);
        running++;
        unawaited(() async {
          final bool spawned = await _spawnWorker(
            session,
            segment,
            settings,
            receivePort.sendPort,
          );
          // 启动失败时释放线程槽位，避免队列卡住。
          if (!spawned) finishRun(segment.index);
        }());
      }
    };

    finishRun = (int index) {
      final _SegmentRun? run = runs[index];
      if (run != null && !run.finished) {
        run.finished = true;
        if (running > 0) running--;
        pump();
      }
      checkDone();
    };

    receivePort.listen((dynamic message) {
      if (message is! Map) return;
      final String type = (message['type'] as String?) ?? '';
      final int index = (message['index'] as num?)?.toInt() ?? -1;

      if (type == 'ready') {
        final SendPort? port = message['port'] as SendPort?;
        if (port != null) session.ports[index] = port;
        return;
      }
      if (type == 'progress') {
        final int downloaded = (message['downloaded'] as num?)?.toInt() ?? 0;
        final DownloadSegment? segment = _segmentAt(task, index);
        if (segment != null) {
          aggregated += downloaded - segment.downloaded;
          segment.downloaded = segment.length > 0
              ? downloaded.clamp(0, segment.length)
              : downloaded;
          if (segment.isDone) {
            segment.status = SegmentStatus.done;
          } else {
            segment.status = SegmentStatus.running;
          }
        }
        task.downloadedBytes = aggregated;
        _notifyThrottled(session);
        return;
      }
      if (type == 'done') {
        session.ports.remove(index);
        finishRun(index);
        return;
      }
      if (type == 'aborted') {
        finishRun(index);
        return;
      }
      if (type == 'error') {
        session.failure = (message['message'] as String?) ?? '分段下载失败';
        finishRun(index);
        return;
      }
    });

    pump();

    if (session.canceled || session.paused) {
      _abortWorkers(session);
    }

    try {
      await completer.future.timeout(
        Duration(hours: 6),
        onTimeout: () {
          session.failure = '下载超时';
        },
      );
    } catch (_) {
      session.failure ??= '下载中断';
    } finally {
      receivePort.close();
      for (final Isolate isolate in session.isolates) {
        isolate.kill(priority: Isolate.immediate);
      }
      session.isolates.clear();
      session.ports.clear();
    }

    // 以分段文件实际长度为准，修正内存中的进度。
    await taskRepository.reconcile(task);
    if (task.totalBytes <= 0) {
      task.totalBytes = task.downloadedBytes;
    }
    for (final DownloadSegment segment in task.segments) {
      if (segment.isDone) segment.status = SegmentStatus.done;
    }
    onChanged();
    await _persistNow();
  }

  DownloadSegment? _segmentAt(DownloadTask task, int index) {
    for (final DownloadSegment segment in task.segments) {
      if (segment.index == index) return segment;
    }
    return null;
  }

  Future<bool> _spawnWorker(
    _Session session,
    DownloadSegment segment,
    AppSettings settings,
    SendPort replyPort,
  ) async {
    final File partFile = taskRepository.partFile(session.task.id, segment.index);
    final Map<String, dynamic> args = <String, dynamic>{
      'replyPort': replyPort,
      'index': segment.index,
      'url': session.task.mirrorUrl,
      'partPath': partFile.path,
      'start': segment.start,
      'end': segment.end,
      'existing': segment.downloaded,
      'timeoutSeconds': settings.timeoutSeconds,
      'maxRetries': settings.maxRetries,
      'speedLimitKbps': settings.speedLimitKbps,
      'proxy': settings.proxy.toJson(),
      'etag': session.task.etag,
    };
    segment.status = SegmentStatus.running;
    try {
      final Isolate isolate = await Isolate.spawn(
        segmentWorkerMain,
        args,
        onError: replyPort,
        onExit: replyPort,
        errorsAreFatal: false,
      );
      session.isolates.add(isolate);
      return true;
    } catch (error) {
      session.failure = '无法启动下载线程: $error';
      return false;
    }
  }

  void _abortWorkers(_Session session) {
    for (final SendPort port in session.ports.values) {
      try {
        port.send('abort');
      } catch (_) {
        // 忽略
      }
    }
  }

  void _notifyThrottled(_Session session) {
    final DateTime now = DateTime.now();
    if (now.difference(session.lastNotify).inMilliseconds < 300) return;
    session.lastNotify = now;
    onChanged();
  }

  Future<void> _merge(_Session session, AppSettings settings) async {
    final DownloadTask task = session.task;
    task.status = DownloadStatus.merging;
    onChanged();
    await _persistNow();

    final String safeName = sanitizeFileName(task.fileName);
    // Android 上先合并到应用私有目录，再由 SAF / MediaStore 写入系统下载目录；
    // 桌面端直接写目标目录。
    final Directory baseDir = AppLinks.isSupported
        ? taskRepository.defaultDownloadDirectory
        : Directory(
            settings.saveDirectory ?? taskRepository.defaultDownloadDirectory.path,
          );
    if (!await baseDir.exists()) {
      await baseDir.create(recursive: true);
    }
    final File target = await _uniqueFile(baseDir, safeName);

    final RandomAccessFile output = await target.open(mode: FileMode.write);
    int copied = 0;
    try {
      for (final DownloadSegment segment in task.segments) {
        final File part = taskRepository.partFile(task.id, segment.index);
        if (!await part.exists()) {
          throw StateError('分段文件缺失: ${part.path}');
        }
        final RandomAccessFile input = await part.open();
        try {
          while (true) {
            final Uint8List chunk = await input.read(1024 * 1024);
            if (chunk.isEmpty) break;
            await output.writeFrom(chunk);
            copied += chunk.length;
          }
        } finally {
          await input.close();
        }
      }
      await output.flush();
    } finally {
      await output.close();
    }

    if (task.totalBytes > 0 && copied != task.totalBytes) {
      await target.delete();
      throw StateError('合并后大小不一致: $copied != ${task.totalBytes}');
    }

    final _PublishResult published = await _publish(target, safeName, settings);

    task.totalBytes = copied;
    task.downloadedBytes = copied;
    task.savePath = published.path;
    task.savedUri = published.uri;
    task.savedLocation = published.location;
    task.status = DownloadStatus.completed;
    task.completedAt = DateTime.now();
    task.error = null;
    for (final DownloadSegment segment in task.segments) {
      segment.downloaded = segment.length < 0 ? copied : segment.length;
      segment.status = SegmentStatus.done;
    }
    await taskRepository.deleteMergedParts(task.id);
    onChanged();
    await _persistNow();
    log.info(
      '下载完成 ${published.location ?? target.path} '
      '($copied 字节)',
    );
  }

  /// 把合并后的临时文件交给系统落盘。
  ///
  /// Android 优先写入用户选择的 SAF 目录，其次写入系统下载目录（MediaStore），
  /// 成功后删除私有目录副本；失败时保留副本，保证文件可用。
  Future<_PublishResult> _publish(
    File staged,
    String fileName,
    AppSettings settings,
  ) async {
    if (!AppLinks.isSupported) {
      return _PublishResult(path: staged.path, location: staged.parent.path);
    }
    final String mimeType = mimeTypeForFileName(fileName);
    SavedFile? saved;
    final String? treeUri = settings.downloadTreeUri;
    if (treeUri != null && treeUri.isNotEmpty) {
      saved = await AppLinks.saveToTree(
        treeUri: treeUri,
        filePath: staged.path,
        fileName: fileName,
        mimeType: mimeType,
      );
    }
    saved ??= await AppLinks.exportToDownloads(
      filePath: staged.path,
      fileName: fileName,
      mimeType: mimeType,
    );
    if (saved == null) {
      log.warn('写入系统下载目录失败，保留应用私有目录副本');
      return _PublishResult(path: staged.path, location: staged.path);
    }
    if (saved.isValid) {
      // 系统目录已有独立副本，删除暂存文件避免重复占用空间。
      try {
        await staged.delete();
      } catch (_) {
        // 忽略：副本仍在，只是多占一份空间。
      }
      return _PublishResult(uri: saved.uri, location: saved.location);
    }
    // Android 9 及以下退化为应用外部目录的绝对路径。
    return _PublishResult(path: saved.location, location: saved.location);
  }



  Future<File> _uniqueFile(Directory dir, String fileName) async {
    final String separator = Platform.pathSeparator;
    String candidate = '${dir.path}$separator$fileName';
    if (!await File(candidate).exists()) return File(candidate);
    final int dot = fileName.lastIndexOf('.');
    final String base = dot > 0 ? fileName.substring(0, dot) : fileName;
    final String ext = dot > 0 ? fileName.substring(dot) : '';
    for (int i = 1; i < 500; i++) {
      candidate = '${dir.path}$separator$base ($i)$ext';
      if (!await File(candidate).exists()) return File(candidate);
    }
    return File('${dir.path}$separator$base-${DateTime.now().millisecondsSinceEpoch}$ext');
  }

  void pause(String id) {
    final DownloadTask? task = taskRepository.byId(id);
    final _Session? session = _sessions[id];
    _queue.remove(id);
    if (session != null) {
      session.paused = true;
      _abortWorkers(session);
    }
    if (task != null && !task.status.isFinished) {
      task.status = DownloadStatus.paused;
      onChanged();
      _persist();
    }
  }

  void cancel(String id) {
    final DownloadTask? task = taskRepository.byId(id);
    final _Session? session = _sessions[id];
    if (session != null) {
      session.canceled = true;
      _abortWorkers(session);
    }
    _queue.remove(id);
    if (task != null) {
      task.status = DownloadStatus.canceled;
      onChanged();
    }
    unawaited(_cleanupFiles(id));
  }

  Future<void> _cleanupFiles(String id) async {
    final DownloadTask? task = taskRepository.byId(id);
    if (task != null && task.savePath != null) {
      final File file = File(task.savePath!);
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {
          // 忽略
        }
      }
    }
    await taskRepository.clearParts(id);
    await _persistNow();
  }

  Future<void> retry(DownloadTask task) async {
    task.error = null;
    task.status = DownloadStatus.queued;
    enqueue(task);
  }

  Future<void> shutdown() async {
    _disposed = true;
    for (final _Session session in _sessions.values) {
      session.canceled = true;
      _abortWorkers(session);
      for (final Isolate isolate in session.isolates) {
        isolate.kill(priority: Isolate.immediate);
      }
    }
    _sessions.clear();
    _queue.clear();
  }

  void _persist() {
    _saveChain = _saveChain.then((_) async {
      try {
        await taskRepository.saveAll();
      } catch (error) {
        log.warn('保存任务失败: $error');
      }
    });
  }

  Future<void> _persistNow() async {
    _saveChain = _saveChain.then((_) async {
      try {
        await taskRepository.saveAll();
      } catch (error) {
        log.warn('保存任务失败: $error');
      }
    });
    await _saveChain;
  }

  String _describeError(Object error) {
    if (error is NetworkException) return error.message;
    return '$error';
  }

}

class _SegmentRun {
  bool finished = false;
}
