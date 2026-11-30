import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import '../core/utils/file_types.dart';
import '../core/utils/logger.dart';
import '../core/utils/url_utils.dart';
import '../data/models/app_settings.dart';
import '../data/models/download_source.dart';
import '../data/models/download_task.dart';
import '../data/repositories/task_repository.dart';
import '../platform/app_links.dart';
import '../services/update_checker.dart';
import '../state/providers.dart';
import 'download_engine.dart';

class DownloadState {
  const DownloadState({
    this.tasks = const <DownloadTask>[],
    this.speeds = const <String, int>{},
  });

  final List<DownloadTask> tasks;
  final Map<String, int> speeds;

  List<DownloadTask> get activeTasks =>
      tasks.where((DownloadTask task) => task.isActive).toList();

  List<DownloadTask> get finishedTasks => tasks
      .where(
        (DownloadTask task) =>
            task.isFinished || task.status == DownloadStatus.completed,
      )
      .toList();

  bool get hasActive => tasks.any((DownloadTask task) => task.isActive);

  /// 可更新任务数：用于底部导航角标与列表红点。
  int get updateCount => tasks
      .where((DownloadTask task) => task.updateAvailable && !task.archived)
      .length;

  DownloadTask? byId(String id) {
    for (final DownloadTask task in tasks) {
      if (task.id == id) return task;
    }
    return null;
  }
}

class DownloadStartException implements Exception {
  DownloadStartException(this.messageKey);

  final String messageKey;

  @override
  String toString() => messageKey;
}

class DownloadNotifier extends Notifier<DownloadState> {
  late DownloadEngine _engine;
  final Map<String, int> _speeds = <String, int>{};
  final Map<String, int> _lastBytes = <String, int>{};
  final Map<String, DateTime> _lastTick = <String, DateTime>{};

  /// 新任务 id -> 待清理的旧任务 id（勾选「删除旧版本」时）。
  final Map<String, String> _pendingOldVersion = <String, String>{};
  bool _disposed = false;
  bool _checkingUpdates = false;
  int _lastNotifiedPercent = -1;
  bool _lastNotifiedPaused = false;

  @override
  DownloadState build() {
    final TaskRepository repository = ref.read(taskRepositoryProvider);
    _engine = DownloadEngine(
      taskRepository: repository,
      mirrorService: ref.read(mirrorServiceProvider),
      readSettings: () => ref.read(settingsProvider),
      onChanged: _onChanged,
    );
    AppLinks.bindDownloadActions(_handleNotificationAction);
    ref.onDispose(() {
      _disposed = true;
      AppLinks.unbindDownloadActions();
      _engine.shutdown();
    });
    // 启动后稍等首帧，再静默检查已下载文件的最新版本。
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (!_disposed) checkAllUpdates();
    });
    return DownloadState(
      tasks: List<DownloadTask>.unmodifiable(repository.tasks),
      speeds: const <String, int>{},
    );
  }

  void _onChanged() {
    if (_disposed) return;
    final TaskRepository repository = ref.read(taskRepositoryProvider);
    final List<DownloadTask> tasks = List<DownloadTask>.unmodifiable(
      repository.tasks,
    );
    final DateTime now = DateTime.now();

    for (final DownloadTask task in tasks) {
      final int? lastBytes = _lastBytes[task.id];
      final DateTime? lastTick = _lastTick[task.id];
      if (task.status == DownloadStatus.downloading &&
          lastBytes != null &&
          lastTick != null) {
        final int elapsed = now.difference(lastTick).inMilliseconds;
        if (elapsed > 50) {
          final int instant =
              ((task.downloadedBytes - lastBytes) * 1000 / elapsed).round();
          final int previous = _speeds[task.id] ?? instant;
          final int smoothed = (previous * 0.65 + instant * 0.35).round();
          _speeds[task.id] = smoothed.clamp(0, 1 << 40);
        }
      }
      if (!task.isActive) {
        _speeds.remove(task.id);
      }
      _lastBytes[task.id] = task.downloadedBytes;
      _lastTick[task.id] = now;
    }

    _sweepOldVersions(tasks);
    state = DownloadState(
      tasks: tasks,
      speeds: Map<String, int>.unmodifiable(_speeds),
    );
    _syncNotification(tasks);
  }

  void _syncNotification(List<DownloadTask> tasks) {
    DownloadTask? active;
    DownloadTask? paused;
    for (final DownloadTask task in tasks) {
      if (task.status == DownloadStatus.downloading) {
        active = task;
        break;
      }
      if (task.status == DownloadStatus.paused && paused == null) {
        paused = task;
      }
    }
    final DownloadTask? target = active ?? paused;
    if (target == null) {
      AppLinks.stopDownloadNotification();
      _lastNotifiedPercent = -1;
      _lastNotifiedPaused = false;
      return;
    }
    final bool isPaused = active == null;
    final int percent = (target.progress * 100).floor();
    if (percent == _lastNotifiedPercent && isPaused == _lastNotifiedPaused) {
      return;
    }
    _lastNotifiedPercent = percent;
    _lastNotifiedPaused = isPaused;
    AppLinks.updateDownloadNotification(
      title: target.fileName,
      text: isPaused
          ? '⏸ ${percent.toString()}%'
          : '${percent.toString()}% · ${_formatSpeed(_speeds[target.id] ?? 0)}',
      progress: percent,
      paused: isPaused,
    );
  }

  /// 通知栏按钮：暂停 / 继续 / 停止当前任务。
  void _handleNotificationAction(String action) {
    DownloadTask? target;
    for (final DownloadTask task in state.tasks) {
      if (task.status == DownloadStatus.downloading) {
        target = task;
        break;
      }
    }
    if (target == null) {
      for (final DownloadTask task in state.tasks) {
        if (task.status == DownloadStatus.paused) {
          target = task;
          break;
        }
      }
    }
    if (target == null) return;
    switch (action) {
      case 'pause':
        pause(target.id);
      case 'resume':
        resume(target);
      case 'stop':
        cancel(target.id);
    }
  }

  String _formatSpeed(int bytesPerSecond) {
    if (bytesPerSecond <= 0) return '—';
    final double kb = bytesPerSecond / 1024;
    if (kb >= 1024) return '${(kb / 1024).toStringAsFixed(1)} MB/s';
    return '${kb.toStringAsFixed(0)} KB/s';
  }

  DownloadEngine get engine => _engine;

  Future<DownloadTask?> startFromUrl(
    String input, {
    String? fileNameOverride,
  }) async {
    final GithubLinkInfo? info = GithubUrlParser.parse(input);
    if (info == null) {
      throw DownloadStartException('invalidLink');
    }

    String url = info.originalUrl;
    GithubLinkKind kind = info.kind;
    if (info.kind == GithubLinkKind.blob) {
      final String? raw = GithubUrlParser.toRawDownloadUrl(info);
      if (raw == null) throw DownloadStartException('invalidLink');
      url = raw;
      kind = GithubLinkKind.raw;
    } else if (!info.isDownloadable) {
      throw DownloadStartException('invalidLink');
    }

    final List<String> pathSegments = Uri.parse(url).pathSegments;
    final String fileName = fileNameOverride ??
        info.fileName ??
        (pathSegments.isEmpty ? 'github-download.bin' : pathSegments.last);

    final TaskRepository repository = ref.read(taskRepositoryProvider);
    for (final DownloadTask existing in repository.tasks) {
      if (existing.source.originalUrl == url && existing.isActive) {
        return existing;
      }
    }

    final DownloadSource source = DownloadSource(
      originalUrl: url,
      kind: _toSourceKind(kind),
      owner: info.owner,
      repo: info.repo,
      tag: info.tag,
      branch: info.branch,
      fileName: fileName,
    );

    final AppSettings settings = ref.read(settingsProvider);
    final DateTime now = DateTime.now();
    final DownloadTask task = DownloadTask(
      id: '${now.microsecondsSinceEpoch}${Random().nextInt(999)}',
      fileName: fileName,
      source: source,
      createdAt: now,
      updatedAt: now,
      // 线程数同时就是分段数。
      segmentCount: settings.threadCount,
      threadCount: settings.threadCount,
      timeoutSeconds: settings.timeoutSeconds,
      maxRetries: settings.maxRetries,
      speedLimitKbps: settings.speedLimitKbps,
    );
    await repository.add(task);
    _engine.enqueue(task);
    _onChanged();
    return task;
  }

  DownloadSourceKind _toSourceKind(GithubLinkKind kind) {
    switch (kind) {
      case GithubLinkKind.releaseAsset:
        return DownloadSourceKind.releaseAsset;
      case GithubLinkKind.archive:
        return DownloadSourceKind.archive;
      case GithubLinkKind.raw:
        return DownloadSourceKind.raw;
      default:
        return DownloadSourceKind.direct;
    }
  }

  void pause(String id) {
    _engine.pause(id);
    _onChanged();
  }

  void resume(DownloadTask task) {
    _engine.enqueue(task);
    _onChanged();
  }

  void cancel(String id) {
    _engine.cancel(id);
    _onChanged();
  }

  Future<void> retry(DownloadTask task) async {
    await _engine.retry(task);
    _onChanged();
  }

  /// 删除任务；[deleteFile] 为 true 时连同已落盘文件一起删除。
  ///
  /// 返回文件是否被成功删除（未要求删除文件时恒为 true）。
  Future<bool> removeTask(DownloadTask task, {bool deleteFile = false}) async {
    _engine.cancel(task.id);
    bool fileRemoved = true;
    if (deleteFile) {
      fileRemoved = await AppLinks.deleteSavedFile(
        uri: task.savedUri,
        path: task.savePath,
      );
    }
    await ref.read(taskRepositoryProvider).remove(task.id);
    _speeds.remove(task.id);
    _lastBytes.remove(task.id);
    _lastTick.remove(task.id);
    _onChanged();
    return fileRemoved;
  }

  /// 安装已下载的 APK；非 APK 或未落盘时返回 [ApkInstallResult.failed]。
  Future<ApkInstallResult> installApk(DownloadTask task) async {
    if (!AppLinks.isSupported) return ApkInstallResult.unsupported;
    if (!isApkFileName(task.fileName)) return ApkInstallResult.failed;
    String? uri = task.savedUri;
    final String? path = task.savePath;
    if ((uri == null || uri.isEmpty) && (path == null || path.isEmpty)) {
      return ApkInstallResult.failed;
    }
    final ApkInstallResult result = await AppLinks.installApk(
      uri: uri ?? '',
      path: path ?? '',
      fileName: task.fileName,
    );
    if (result == ApkInstallResult.permissionRequested) {
      log.info('首次安装 ${task.fileName} 需授予「安装未知应用」权限');
    }
    return result;
  }

  Future<bool> openFile(DownloadTask task) async {
    final String mimeType = mimeTypeForFileName(task.fileName);
    final String? uri = task.savedUri;
    if (uri != null && uri.isNotEmpty) {
      return AppLinks.openContentUri(uri: uri, mimeType: mimeType);
    }
    final String? path = task.savePath;
    if (path == null) return false;
    try {
      final OpenResult result = await OpenFilex.open(path);
      return result.type == ResultType.done;
    } catch (_) {
      return false;
    }
  }

  Future<bool> shareFile(DownloadTask task) async {
    final String mimeType = mimeTypeForFileName(task.fileName);
    final String? uri = task.savedUri;
    if (uri != null && uri.isNotEmpty) {
      return AppLinks.shareContentUri(
        uri: uri,
        mimeType: mimeType,
        title: task.fileName,
      );
    }
    final String? path = task.savePath;
    if (path == null) return false;
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(path)],
          subject: task.fileName,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> exportToDownloads(DownloadTask task) async {
    // 已落在系统下载目录（SAF / MediaStore）时无需再次导出。
    final String? uri = task.savedUri;
    if (uri != null && uri.isNotEmpty) return true;
    final String? path = task.savePath;
    if (path == null) return false;
    final SavedFile? saved = await AppLinks.exportToDownloads(
      filePath: path,
      fileName: task.fileName,
      mimeType: mimeTypeForFileName(task.fileName),
    );
    if (saved == null || !saved.isValid) return false;
    task.savedUri = saved.uri;
    task.savedLocation = saved.location;
    await ref.read(taskRepositoryProvider).saveAll();
    _onChanged();
    return true;
  }

  Future<UpdateCheckResult> checkUpdate(DownloadTask task) async {
    final UpdateCheckResult result = await ref
        .read(updateCheckerProvider)
        .check(task);
    if (result.status != UpdateStatus.failed) {
      _applyUpdateResult(task, result);
      await ref.read(taskRepositoryProvider).saveAll();
      _onChanged();
    }
    return result;
  }

  /// 把检查结果写回任务（红点与「更新」按钮的依据）。
  void _applyUpdateResult(DownloadTask task, UpdateCheckResult result) {
    task.updateCheckedAt = DateTime.now();
    task.latestTag = result.latestTag;
    if (result.status == UpdateStatus.updateAvailable) {
      task.updateAvailable = true;
      task.latestUrl = result.downloadUrl;
      task.latestFileName = result.fileName;
    } else {
      task.updateAvailable = false;
      task.latestUrl = null;
      task.latestFileName = null;
    }
  }

  /// App 启动时批量探测最新版本；网络异常时保持原有状态。
  Future<void> checkAllUpdates() async {
    if (_checkingUpdates || _disposed) return;
    _checkingUpdates = true;
    try {
      final List<DownloadTask> candidates = ref
          .read(taskRepositoryProvider)
          .tasks
          .where(
            (DownloadTask task) =>
                task.status == DownloadStatus.completed &&
                !task.archived &&
                task.canCheckUpdate,
          )
          .take(20)
          .toList();
      for (final DownloadTask task in candidates) {
        if (_disposed) return;
        try {
          await checkUpdate(task);
        } catch (error) {
          log.warn('检查更新失败 ${task.fileName}: $error');
        }
      }
    } finally {
      _checkingUpdates = false;
    }
  }

  /// 下载最新版本；[deleteOld] 为 true 时在新版本完成后删除旧文件与旧任务。
  Future<DownloadTask?> applyUpdate(
    DownloadTask task, {
    bool deleteOld = true,
  }) async {
    final String? url = task.latestUrl;
    if (url == null) return null;
    final TaskRepository repository = ref.read(taskRepositoryProvider);
    final AppSettings settings = ref.read(settingsProvider);
    final DateTime now = DateTime.now();
    final String fileName = task.latestFileName ?? task.fileName;
    final DownloadTask updated = DownloadTask(
      id: '${now.microsecondsSinceEpoch}${Random().nextInt(999)}',
      fileName: fileName,
      source: DownloadSource(
        originalUrl: url,
        kind: task.source.kind,
        owner: task.source.owner,
        repo: task.source.repo,
        tag: task.latestTag ?? task.source.tag,
        branch: task.source.branch,
        fileName: fileName,
      ),
      createdAt: now,
      updatedAt: now,
      segmentCount: settings.threadCount,
      threadCount: settings.threadCount,
      timeoutSeconds: settings.timeoutSeconds,
      maxRetries: settings.maxRetries,
      speedLimitKbps: settings.speedLimitKbps,
    );
    await repository.add(updated);
    task.updateAvailable = false;
    await repository.saveAll();
    if (deleteOld) {
      _pendingOldVersion[updated.id] = task.id;
    }
    _engine.enqueue(updated);
    _onChanged();
    return updated;
  }

  /// 归档 / 取消归档（归档仅隐藏记录，不删除文件）。
  Future<void> setArchived(Iterable<String> ids, {bool archived = true}) async {
    final TaskRepository repository = ref.read(taskRepositoryProvider);
    for (final String id in ids) {
      final DownloadTask? task = repository.byId(id);
      if (task == null) continue;
      task.archived = archived;
      if (archived) task.updateAvailable = false;
      task.updatedAt = DateTime.now();
    }
    await repository.saveAll();
    _onChanged();
  }

  /// 批量删除；[deleteFile] 为 true 时连同已落盘文件一起删除。
  Future<void> removeTasks(
    Iterable<String> ids, {
    bool deleteFile = false,
  }) async {
    final TaskRepository repository = ref.read(taskRepositoryProvider);
    for (final String id in ids) {
      final DownloadTask? task = repository.byId(id);
      if (task == null) continue;
      await removeTask(task, deleteFile: deleteFile);
    }
  }

  void clearFinished() {
    final TaskRepository repository = ref.read(taskRepositoryProvider);
    for (final DownloadTask task in List<DownloadTask>.from(repository.tasks)) {
      if (task.status == DownloadStatus.completed ||
          task.status == DownloadStatus.canceled) {
        repository.remove(task.id);
      }
    }
    _onChanged();
  }

  /// 新版本下载完成后清理旧版本（deleteOld 勾选时）。
  void _sweepOldVersions(List<DownloadTask> tasks) {
    if (_pendingOldVersion.isEmpty) return;
    final TaskRepository repository = ref.read(taskRepositoryProvider);
    for (final MapEntry<String, String> entry
        in _pendingOldVersion.entries.toList()) {
      final DownloadTask? fresh = _find(tasks, entry.key);
      if (fresh == null) {
        _pendingOldVersion.remove(entry.key);
        continue;
      }
      switch (fresh.status) {
        case DownloadStatus.completed:
          _pendingOldVersion.remove(entry.key);
          final DownloadTask? old = repository.byId(entry.value);
          if (old != null) {
            log.info('新版本完成，删除旧版本 ${old.fileName}');
            unawaited(removeTask(old, deleteFile: true));
          }
        case DownloadStatus.failed:
        case DownloadStatus.canceled:
          _pendingOldVersion.remove(entry.key);
        default:
          break;
      }
    }
  }

  DownloadTask? _find(List<DownloadTask> tasks, String id) {
    for (final DownloadTask task in tasks) {
      if (task.id == id) return task;
    }
    return null;
  }
}
