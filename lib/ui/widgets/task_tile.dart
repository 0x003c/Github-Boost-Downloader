import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/file_types.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/download_task.dart';
import '../../download/download_notifier.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../platform/app_links.dart';
import '../../services/update_checker.dart';
import '../../state/providers.dart';
import '../theme/app_theme.dart';
import 'task_action_helpers.dart';
import 'update_dialog.dart';

String downloadStatusLabel(AppLocalizations l10n, DownloadStatus status) {
  switch (status) {
    case DownloadStatus.queued:
      return l10n.statusQueued;
    case DownloadStatus.probing:
      return l10n.statusProbing;
    case DownloadStatus.downloading:
      return l10n.statusDownloading;
    case DownloadStatus.paused:
      return l10n.statusPaused;
    case DownloadStatus.merging:
      return l10n.statusMerging;
    case DownloadStatus.completed:
      return l10n.statusCompleted;
    case DownloadStatus.failed:
      return l10n.statusFailed;
    case DownloadStatus.canceled:
      return l10n.statusCanceled;
  }
}

Color statusColor(ColorScheme scheme, DownloadStatus status) {
  switch (status) {
    case DownloadStatus.completed:
      return const Color(0xFF16A34A);
    case DownloadStatus.failed:
      return scheme.error;
    case DownloadStatus.paused:
    case DownloadStatus.canceled:
      return scheme.onSurfaceVariant;
    case DownloadStatus.queued:
    case DownloadStatus.probing:
      return const Color(0xFFF59E0B);
    case DownloadStatus.downloading:
    case DownloadStatus.merging:
      return scheme.primary;
  }
}

class TaskTile extends ConsumerWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onTap,
    this.onLongPress,
    this.onToggleSelect,
    this.selectionMode = false,
    this.selected = false,
  });

  final DownloadTask task;
  final VoidCallback onTap;

  /// 长按进入多选；为 null 时不响应长按。
  final VoidCallback? onLongPress;

  /// 多选模式下点击卡片切换选中状态。
  final VoidCallback? onToggleSelect;

  /// 多选模式下点击卡片即切换选中状态。
  final bool selectionMode;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int speed = ref.watch(
      downloadProvider.select(
        (DownloadState state) => state.speeds[task.id] ?? 0,
      ),
    );
    final DownloadNotifier notifier = ref.read(downloadProvider.notifier);
    final Color accent = statusColor(theme.colorScheme, task.status);
    final bool active = task.status == DownloadStatus.downloading;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppTheme.normalMotion,
      curve: AppTheme.expressiveCurve,
      builder: (BuildContext context, double value, Widget? child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 12),
            child: child,
          ),
        );
      },
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: selected
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
                side: BorderSide(
                  color: theme.colorScheme.primary,
                  width: 1.6,
                ),
              )
            : null,
        child: InkWell(
          onTap: selectionMode ? onToggleSelect : onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _FileBadge(
                      accent: accent,
                      fileName: task.fileName,
                      hasUpdate: task.updateAvailable,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  task.fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              if (task.updateAvailable) ...<Widget>[
                                const SizedBox(width: 8),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.error,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _subtitle(l10n),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (selectionMode)
                      _SelectionMark(selected: selected)
                    else
                      _StatusPill(
                        label: downloadStatusLabel(l10n, task.status),
                        color: accent,
                        pulsing: active,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: task.progress),
                    duration: const Duration(milliseconds: 360),
                    curve: Curves.easeOutCubic,
                    builder: (BuildContext context, double value, _) {
                      return Stack(
                        children: <Widget>[
                          Container(
                            height: 10,
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.10,
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: value.clamp(0.0001, 1),
                            child: Container(
                              height: 10,
                              decoration: BoxDecoration(
                                gradient: AppTheme.progressGradient(
                                  theme.colorScheme,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Text(
                      '${Formatters.percent(task.progress)} · '
                      '${Formatters.bytes(task.downloadedBytes, locale: Localizations.localeOf(context).toLanguageTag())}'
                      '${task.totalBytes > 0 ? ' / ${Formatters.bytes(task.totalBytes, locale: Localizations.localeOf(context).toLanguageTag())}' : ''}',
                      style: theme.textTheme.labelSmall,
                    ),
                    const Spacer(),
                    if (active)
                      Text(
                        '${Formatters.speed(speed)} · ${l10n.eta} ${Formatters.eta(task.remainingBytes, speed)}',
                        style: theme.textTheme.labelSmall,
                      ),
                  ],
                ),
                if (!selectionMode) ...<Widget>[
                  const SizedBox(height: 6),
                  _TaskActions(task: task, notifier: notifier),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _subtitle(AppLocalizations l10n) {
    final String? repo = task.source.repositorySlug;
    final String mirror = task.mirrorName ?? l10n.mirrorDirect;
    if (repo != null) return '$repo · $mirror';
    return mirror;
  }
}

class _TaskActions extends ConsumerWidget {
  const _TaskActions({required this.task, required this.notifier});

  final DownloadTask task;
  final DownloadNotifier notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final List<Widget> actions = <Widget>[];
    final bool canInstall = AppLinks.isSupported && isApkFileName(task.fileName);

    Widget iconButton(
      IconData icon,
      String tooltip,
      VoidCallback onPressed, {
      Color? color,
    }) {
      return IconButton(
        icon: Icon(icon, size: 20),
        tooltip: tooltip,
        onPressed: onPressed,
        color: color ?? theme.colorScheme.onSurfaceVariant,
      );
    }

    void remove() => confirmAndDeleteTask(context, ref, task);

    switch (task.status) {
      case DownloadStatus.downloading:
      case DownloadStatus.probing:
      case DownloadStatus.queued:
      case DownloadStatus.merging:
        actions.add(iconButton(Icons.pause_rounded, l10n.actionPause, () => notifier.pause(task.id)));
        actions.add(iconButton(Icons.close_rounded, l10n.actionCancel, () => notifier.cancel(task.id)));
        break;
      case DownloadStatus.paused:
        actions.add(iconButton(Icons.play_arrow_rounded, l10n.actionResume, () => notifier.resume(task)));
        actions.add(iconButton(Icons.close_rounded, l10n.actionCancel, () => notifier.cancel(task.id)));
        break;
      case DownloadStatus.failed:
      case DownloadStatus.canceled:
        actions.add(iconButton(Icons.refresh_rounded, l10n.actionRetry, () => notifier.retry(task)));
        actions.add(iconButton(Icons.delete_outline_rounded, l10n.actionDelete, remove));
        break;
      case DownloadStatus.completed:
        if (canInstall) {
          actions.add(
            iconButton(
              Icons.install_mobile_rounded,
              l10n.actionInstall,
              () => installApkTask(context, ref, task),
              color: theme.colorScheme.primary,
            ),
          );
        }
        actions.add(iconButton(Icons.open_in_new_rounded, l10n.actionOpen, () => notifier.openFile(task)));
        actions.add(iconButton(Icons.ios_share_rounded, l10n.actionShare, () => notifier.shareFile(task)));
        actions.add(
          iconButton(
            Icons.system_update_alt_rounded,
            task.updateAvailable ? l10n.actionUpdate : l10n.actionCheckUpdate,
            () => _handleUpdate(context),
            color: task.updateAvailable
                ? theme.colorScheme.error
                : null,
          ),
        );
        actions.add(iconButton(Icons.delete_outline_rounded, l10n.actionDelete, remove));
        break;
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: actions,
    );
  }

  /// 「更新」按钮：已探测到新版本时直接弹窗，否则先检查再弹窗。
  Future<void> _handleUpdate(BuildContext context) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    if (!task.updateAvailable || task.latestUrl == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.updateChecking)));
      final UpdateCheckResult result = await notifier.checkUpdate(task);
      if (!context.mounted) return;
      messenger.hideCurrentSnackBar();
      switch (result.status) {
        case UpdateStatus.updateAvailable:
          break;
        case UpdateStatus.latest:
          messenger.showSnackBar(SnackBar(content: Text(l10n.updateLatest)));
          return;
        case UpdateStatus.unsupported:
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.updateUnsupported)),
          );
          return;
        case UpdateStatus.failed:
          messenger.showSnackBar(SnackBar(content: Text(l10n.updateFailed)));
          return;
      }
    }
    if (!context.mounted) return;
    final bool? deleteOld = await showUpdateDialog(context, task: task);
    if (deleteOld == null || !context.mounted) return;
    final DownloadTask? started = await notifier.applyUpdate(
      task,
      deleteOld: deleteOld,
    );
    if (started == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.updateFailed)));
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.updateAvailable(task.latestTag ?? ''))),
    );
  }
}

class _FileBadge extends StatelessWidget {
  const _FileBadge({
    required this.accent,
    required this.fileName,
    this.hasUpdate = false,
  });

  final Color accent;
  final String fileName;

  /// 有新版本时在徽标右上角点一颗红点。
  final bool hasUpdate;

  @override
  Widget build(BuildContext context) {
    final String ext = fileName.contains('.')
        ? fileName.split('.').last.toUpperCase()
        : 'FILE';
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            color: accent.withValues(alpha: 0.12),
          ),
          alignment: Alignment.center,
          child: Text(
            ext.length > 4 ? ext.substring(0, 4) : ext,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: accent,
              letterSpacing: 0.4,
            ),
          ),
        ),
        if (hasUpdate)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.surface,
                  width: 2,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 多选模式下右上角的勾选标记。
class _SelectionMark extends StatelessWidget {
  const _SelectionMark({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: AppTheme.fastMotion,
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? scheme.primary : Colors.transparent,
        border: Border.all(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: 1.6,
        ),
      ),
      child: selected
          ? Icon(Icons.check_rounded, size: 16, color: scheme.onPrimary)
          : null,
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.pulsing,
  });

  final String label;
  final Color color;
  final bool pulsing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
