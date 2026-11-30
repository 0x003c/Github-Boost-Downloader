import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/download_task.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../platform/app_links.dart';
import '../../state/providers.dart';
import 'delete_task_dialog.dart';

/// 任务是否已经落到磁盘（决定删除面板是否给出「连同文件删除」选项）。
bool taskHasFile(DownloadTask task) {
  final bool hasUri = task.savedUri?.isNotEmpty ?? false;
  final bool hasPath = task.savePath?.isNotEmpty ?? false;
  return hasUri || hasPath;
}

/// 删除入口：先问「只删任务」还是「连文件一起删」，再执行。
Future<void> confirmAndDeleteTask(
  BuildContext context,
  WidgetRef ref,
  DownloadTask task, {
  VoidCallback? onDeleted,
}) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final DeleteTaskChoice choice = await showDeleteTaskDialog(
    context,
    fileName: task.fileName,
    hasFile: taskHasFile(task),
  );
  if (choice == DeleteTaskChoice.cancel) return;

  final bool deleteFile = choice == DeleteTaskChoice.recordAndFile;
  final bool fileRemoved = await ref
      .read(downloadProvider.notifier)
      .removeTask(task, deleteFile: deleteFile);
  if (deleteFile && !fileRemoved) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.fileDeleteFailed)));
  }
  onDeleted?.call();
}

/// 安装入口：仅 Android + APK；首次调用会引导到「安装未知应用」授权页。
Future<void> installApkTask(
  BuildContext context,
  WidgetRef ref,
  DownloadTask task,
) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final ApkInstallResult result = await ref
      .read(downloadProvider.notifier)
      .installApk(task);
  switch (result) {
    case ApkInstallResult.started:
      break;
    case ApkInstallResult.permissionRequested:
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.installPermissionNeeded)),
      );
    case ApkInstallResult.unsupported:
    case ApkInstallResult.failed:
      messenger.showSnackBar(SnackBar(content: Text(l10n.installFailed)));
  }
}
