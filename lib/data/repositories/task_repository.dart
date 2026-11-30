import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/storage/json_store.dart';
import '../../core/utils/logger.dart';
import '../../platform/app_links.dart';
import '../models/download_task.dart';

/// 任务与分段文件的持久化。分段文件与任务一一对应，便于断点续传。
class TaskRepository {
  TaskRepository._(this.supportDirectory);

  static Future<TaskRepository> create() async {
    final Directory support = await getApplicationSupportDirectory();
    final TaskRepository repository = TaskRepository._(support);
    await repository._init();
    return repository;
  }

  final Directory supportDirectory;

  late final JsonStore _store;
  late final Directory partsRoot;
  late final Directory defaultDownloadDirectory;
  List<DownloadTask> _tasks = <DownloadTask>[];

  List<DownloadTask> get tasks => _tasks;

  Future<void> _init() async {
    _store = JsonStore(File('${supportDirectory.path}/tasks.json'));
    partsRoot = Directory('${supportDirectory.path}/parts');
    if (!await partsRoot.exists()) {
      await partsRoot.create(recursive: true);
    }
    // 桌面端直接落在系统的「下载」目录；Android 上 getDownloadsDirectory 返回 null，
    // 此时用应用私有目录暂存，合并完成后通过 SAF / MediaStore 写入系统下载目录。
    final Directory? systemDownloads = await getDownloadsDirectory();
    final Directory documents = await getApplicationDocumentsDirectory();
    final Directory base = systemDownloads ?? documents;
    defaultDownloadDirectory = Directory(
      '${base.path}${Platform.pathSeparator}${AppLinks.defaultFolderName}',
    );
    if (!await defaultDownloadDirectory.exists()) {
      await defaultDownloadDirectory.create(recursive: true);
    }
    await load();
  }

  Future<void> load() async {
    final Map<String, dynamic>? json = await _store.readMap();
    final List<dynamic> raw = (json?['tasks'] as List<dynamic>?) ?? <dynamic>[];
    final List<DownloadTask> loaded = <DownloadTask>[];
    for (final dynamic item in raw) {
      if (item is Map) {
        try {
          loaded.add(DownloadTask.fromJson(item.cast<String, dynamic>()));
        } catch (error) {
          log.warn('任务解析失败，忽略一条记录: $error');
        }
      }
    }

    for (final DownloadTask task in loaded) {
      // 上次异常退出时未完成的任务，启动后统一标记为暂停，等待用户恢复。
      if (task.status.isActive) {
        task.status = DownloadStatus.paused;
        task.error = null;
      }
      await reconcile(task);
    }
    loaded.sort((DownloadTask a, DownloadTask b) => b.createdAt.compareTo(a.createdAt));
    _tasks = loaded;
  }

  /// 用分段文件实际长度修正下载进度，避免异常退出造成的数据错位。
  Future<void> reconcile(DownloadTask task) async {
    if (task.status == DownloadStatus.completed) return;
    int total = 0;
    for (final DownloadSegment segment in task.segments) {
      final File file = partFile(task.id, segment.index);
      int length = 0;
      if (await file.exists()) {
        length = await file.length();
      }
      final int fixed = length > segment.length ? segment.length : length;
      segment.downloaded = fixed;
      if (fixed >= segment.length) {
        segment.status = SegmentStatus.done;
      } else if (segment.status == SegmentStatus.done) {
        segment.status = SegmentStatus.pending;
      }
      total += fixed;
    }
    task.downloadedBytes = total;
  }

  String partsDirectoryFor(String taskId) =>
      '${partsRoot.path}/$taskId';

  File partFile(String taskId, int index) =>
      File('${partsDirectoryFor(taskId)}/part_$index');

  File get manifestFile =>
      File('${supportDirectory.path}/tasks.json');

  Future<void> ensurePartsDirectory(String taskId) async {
    final Directory dir = Directory(partsDirectoryFor(taskId));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
  }

  Future<void> saveAll() async {
    final List<Map<String, dynamic>> encoded = _tasks
        .map((DownloadTask task) => task.toJson())
        .toList();
    await _store.writeMap(<String, dynamic>{'tasks': encoded});
  }

  Future<void> add(DownloadTask task) async {
    _tasks = <DownloadTask>[task, ..._tasks];
    await saveAll();
  }

  Future<void> remove(String id) async {
    _tasks = _tasks.where((DownloadTask task) => task.id != id).toList();
    await clearParts(id);
    await saveAll();
  }

  Future<void> clearParts(String id) async {
    final Directory dir = Directory(partsDirectoryFor(id));
    if (await dir.exists()) {
      try {
        await dir.delete(recursive: true);
      } catch (error) {
        log.warn('清理分段目录失败: $error');
      }
    }
  }

  /// 合并完成后删除分段文件。
  Future<void> deleteMergedParts(String id) => clearParts(id);

  DownloadTask? byId(String id) {
    for (final DownloadTask task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  /// 供调试导出。
  String dumpJson() => jsonEncode(<String, dynamic>{
    'tasks': _tasks.map((DownloadTask task) => task.toJson()).toList(),
  });
}
