import 'dart:io';

import 'package:flutter/services.dart';

import '../core/utils/logger.dart';

/// 通过 SAF（Storage Access Framework）选中的目录。
class PickedFolder {
  const PickedFolder({required this.uri, required this.label});

  final String uri;
  final String label;
}

/// APK 安装请求的结果。
enum ApkInstallResult {
  /// 已拉起系统安装器。
  started,

  /// 首次安装需要先授予「安装未知应用」权限，已跳转系统设置。
  permissionRequested,

  /// 当前平台不支持（非 Android）。
  unsupported,

  /// 启动失败（文件缺失或没有安装器）。
  failed,
}

/// 文件落盘结果：content:// uri 与可读位置。
class SavedFile {
  const SavedFile({required this.uri, required this.location});

  final String uri;
  final String location;

  bool get isValid => uri.isNotEmpty;
}

/// Android 平台能力桥接：外部链接、目录选择、文件落盘、前台服务通知。
class AppLinks {
  AppLinks._();

  static const MethodChannel _channel = MethodChannel(
    'com.xmper.github_boost_downloader/platform',
  );
  static const EventChannel _linkEvents = EventChannel(
    'com.xmper.github_boost_downloader/links',
  );

  /// 系统「下载」目录下的应用子目录，全平台统一命名。
  static const String defaultFolderName = 'GithubBoostDownloader';

  static bool get isSupported => Platform.isAndroid;

  static Future<String?> initialLink() async {
    if (!isSupported) return null;
    try {
      final String? link = await _channel.invokeMethod<String>('getInitialLink');
      return (link == null || link.isEmpty) ? null : link;
    } catch (error) {
      log.warn('读取启动链接失败: $error');
      return null;
    }
  }

  static Stream<String> linkStream() {
    if (!isSupported) return const Stream<String>.empty();
    return _linkEvents
        .receiveBroadcastStream()
        .where((dynamic event) => event is String && event.isNotEmpty)
        .cast<String>();
  }

  /// 弹出系统文件夹选择器（ACTION_OPEN_DOCUMENT_TREE），用户取消时返回 null。
  static Future<PickedFolder?> pickDownloadTree() async {
    if (!isSupported) return null;
    try {
      final Map<Object?, Object?>? value = await _channel
          .invokeMethod<Map<Object?, Object?>>('pickDownloadTree');
      if (value == null) return null;
      final String uri = (value['uri'] as String?) ?? '';
      if (uri.isEmpty) return null;
      return PickedFolder(
        uri: uri,
        label: (value['label'] as String?) ?? defaultFolderName,
      );
    } catch (error) {
      log.warn('选择下载目录失败: $error');
      return null;
    }
  }

  /// 把已下载的临时文件写入 SAF 目录。
  static Future<SavedFile?> saveToTree({
    required String treeUri,
    required String filePath,
    required String fileName,
    required String mimeType,
  }) async {
    if (!isSupported) return null;
    try {
      final Map<Object?, Object?>? value = await _channel
          .invokeMethod<Map<Object?, Object?>>('saveToTree', <String, dynamic>{
            'treeUri': treeUri,
            'filePath': filePath,
            'fileName': fileName,
            'mimeType': mimeType,
          });
      if (value == null) return null;
      return SavedFile(
        uri: (value['uri'] as String?) ?? '',
        location: (value['location'] as String?) ?? defaultFolderName,
      );
    } catch (error) {
      log.warn('写入所选目录失败: $error');
      return null;
    }
  }

  /// 通过 MediaStore 写入系统下载目录（Android 10+ 无需存储权限）。
  static Future<SavedFile?> exportToDownloads({
    required String filePath,
    required String fileName,
    required String mimeType,
  }) async {
    if (!isSupported) return null;
    try {
      final Map<Object?, Object?>? value = await _channel
          .invokeMethod<Map<Object?, Object?>>(
            'exportToDownloads',
            <String, dynamic>{
              'filePath': filePath,
              'fileName': fileName,
              'mimeType': mimeType,
              'relativePath': 'Download/$defaultFolderName',
            },
          );
      if (value == null) return null;
      return SavedFile(
        uri: (value['uri'] as String?) ?? '',
        location: (value['location'] as String?) ?? defaultFolderName,
      );
    } catch (error) {
      log.warn('导出到系统下载目录失败: $error');
      return null;
    }
  }

  /// 用系统应用打开 content:// 文件。
  static Future<bool> openContentUri({
    required String uri,
    required String mimeType,
  }) async {
    if (!isSupported) return false;
    try {
      final bool? ok = await _channel.invokeMethod<bool>('openContentUri', {
        'uri': uri,
        'mimeType': mimeType,
      });
      return ok ?? false;
    } catch (error) {
      log.warn('打开文件失败: $error');
      return false;
    }
  }

  /// 分享 content:// 文件。
  static Future<bool> shareContentUri({
    required String uri,
    required String mimeType,
    required String title,
  }) async {
    if (!isSupported) return false;
    try {
      final bool? ok = await _channel.invokeMethod<bool>('shareContentUri', {
        'uri': uri,
        'mimeType': mimeType,
        'title': title,
      });
      return ok ?? false;
    } catch (error) {
      log.warn('分享文件失败: $error');
      return false;
    }
  }

  /// 安装已下载的 APK（仅 Android）。
  ///
  /// 首次调用会跳转「安装未知应用」授权页，授权返回后原生侧会自动继续安装。
  static Future<ApkInstallResult> installApk({
    required String uri,
    required String path,
    required String fileName,
  }) async {
    if (!isSupported) return ApkInstallResult.unsupported;
    try {
      final String? status = await _channel.invokeMethod<String>(
        'installApk',
        <String, dynamic>{'uri': uri, 'path': path, 'fileName': fileName},
      );
      return switch (status) {
        'started' => ApkInstallResult.started,
        'permission_requested' => ApkInstallResult.permissionRequested,
        _ => ApkInstallResult.failed,
      };
    } catch (error) {
      log.warn('启动安装失败: $error');
      return ApkInstallResult.failed;
    }
  }

  /// 删除已落盘文件（content uri 优先，找不到时退回本地路径）。
  static Future<bool> deleteSavedFile({String? uri, String? path}) async {
    if (!isSupported) return false;
    if ((uri == null || uri.isEmpty) && (path == null || path.isEmpty)) {
      return false;
    }
    try {
      final bool? ok = await _channel.invokeMethod<bool>(
        'deleteSavedFile',
        <String, dynamic>{'uri': uri ?? '', 'path': path ?? ''},
      );
      return ok ?? false;
    } catch (error) {
      log.warn('删除文件失败: $error');
      return false;
    }
  }

  static Future<void> updateDownloadNotification({
    required String title,
    required String text,
    required int progress,
    bool paused = false,
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('updateNotification', {
        'title': title,
        'text': text,
        'progress': progress,
        'paused': paused,
      });
    } catch (error) {
      log.debug('更新通知失败: $error');
    }
  }

  /// 通知栏「暂停/继续/停止」动作的回调（action: pause/stop）。
  static void Function(String action)? onDownloadAction;
  static bool _downloadActionBound = false;

  /// 绑定通知栏操作回调；重复调用只会安装一次原生处理函数。
  static void bindDownloadActions(void Function(String action) handler) {
    onDownloadAction = handler;
    if (!isSupported || _downloadActionBound) return;
    _downloadActionBound = true;
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method != 'downloadAction') return null;
      final Object? args = call.arguments;
      final String? action = args is Map ? args['action'] as String? : null;
      if (action != null) onDownloadAction?.call(action);
      return null;
    });
  }

  static void unbindDownloadActions() {
    onDownloadAction = null;
  }

  static Future<void> stopDownloadNotification() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('stopNotification');
    } catch (error) {
      log.debug('停止通知失败: $error');
    }
  }
}
