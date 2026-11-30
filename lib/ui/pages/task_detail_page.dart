import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/file_types.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/download_task.dart';
import '../../download/download_notifier.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../platform/app_links.dart';
import '../../state/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/task_action_helpers.dart';
import '../widgets/task_tile.dart' show downloadStatusLabel, statusColor;

class TaskDetailPage extends ConsumerWidget {
  const TaskDetailPage({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DownloadState state = ref.watch(downloadProvider);
    final DownloadTask? task = state.byId(taskId);
    final ThemeData theme = Theme.of(context);

    if (task == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.detailTitle)),
        body: Center(child: Text(l10n.taskNotFound)),
      );
    }

    final int speed = state.speeds[task.id] ?? 0;
    final String localeTag = Localizations.localeOf(context).toLanguageTag();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.detailTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.actionDelete,
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _delete(context, ref, task),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: <Widget>[
          Center(
            child: SizedBox(
              width: 168,
              height: 168,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  SizedBox(
                    width: 168,
                    height: 168,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: task.progress),
                      duration: AppTheme.normalMotion,
                      curve: Curves.easeOutCubic,
                      builder: (BuildContext context, double value, _) {
                        return CircularProgressIndicator(
                          value: value,
                          strokeWidth: 12,
                          strokeCap: StrokeCap.round,
                          backgroundColor: theme.colorScheme.primary.withValues(
                            alpha: 0.10,
                          ),
                        );
                      },
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        Formatters.percent(task.progress),
                        style: theme.textTheme.displaySmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        downloadStatusLabel(l10n, task.status),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: statusColor(theme.colorScheme, task.status),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            task.fileName,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            task.source.repositorySlug ??
                Uri.parse(task.source.originalUrl).host,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              _Metric(
                label: l10n.downloaded,
                value:
                    '${Formatters.bytes(task.downloadedBytes, locale: localeTag)}'
                    '${task.totalBytes > 0 ? ' / ${Formatters.bytes(task.totalBytes, locale: localeTag)}' : ''}',
              ),
              _Metric(label: l10n.speed, value: Formatters.speed(speed)),
              _Metric(
                label: l10n.eta,
                value: Formatters.eta(task.remainingBytes, speed),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _Actions(task: task),
          if (task.error != null) ...<Widget>[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      task.error!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          _SectionCard(
            title: l10n.detailSegments,
            child: Column(
              children: <Widget>[
                for (final DownloadSegment segment in task.segments)
                  _SegmentRow(
                    segment: segment,
                    localeTag: localeTag,
                    color: theme.colorScheme.primary,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: l10n.detailSource,
            child: Column(
              children: <Widget>[
                _InfoRow(
                  label: l10n.detailRepo,
                  value: task.source.repositorySlug ?? '—',
                ),
                _InfoRow(
                  label: l10n.detailTag,
                  value: task.source.tag ?? task.source.branch ?? '—',
                ),
                _InfoRow(
                  label: l10n.detailMirror,
                  value: task.mirrorName ?? l10n.mirrorDirect,
                ),
                if (task.savedLocation != null)
                  _InfoRow(
                    label: l10n.downloadOptionsSaveTo,
                    value: task.savedLocation!,
                  ),
                _InfoRow(
                  label: l10n.detailOriginalUrl,
                  value: task.source.originalUrl,
                  copyable: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: l10n.detailParams,
            child: Column(
              children: <Widget>[
                _InfoRow(
                  label: l10n.threads,
                  value: '${task.threadCount}',
                ),
                _InfoRow(
                  label: l10n.timeoutSeconds,
                  value: l10n.secondsValue(task.timeoutSeconds),
                ),
                _InfoRow(
                  label: l10n.retryCount,
                  value: '${task.maxRetries}',
                ),
                _InfoRow(
                  label: l10n.settingsSpeedLimit,
                  value: Formatters.speedLimit(
                    task.speedLimitKbps,
                    unlimited: l10n.unlimited,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    DownloadTask task,
  ) {
    // 删除后详情页已无对应任务，回到列表。
    return confirmAndDeleteTask(
      context,
      ref,
      task,
      onDeleted: () {
        if (context.mounted) Navigator.of(context).pop();
      },
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(value, style: theme.textTheme.titleSmall),
          const SizedBox(height: 2),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.task});

  final DownloadTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DownloadNotifier notifier = ref.read(downloadProvider.notifier);
    final List<Widget> buttons = <Widget>[];

    switch (task.status) {
      case DownloadStatus.downloading:
      case DownloadStatus.probing:
      case DownloadStatus.queued:
      case DownloadStatus.merging:
        buttons.add(
          FilledButton.icon(
            onPressed: () => notifier.pause(task.id),
            icon: const Icon(Icons.pause_rounded),
            label: Text(l10n.actionPause),
          ),
        );
        break;
      case DownloadStatus.paused:
        buttons.add(
          FilledButton.icon(
            onPressed: () => notifier.resume(task),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(l10n.actionResume),
          ),
        );
        break;
      case DownloadStatus.failed:
      case DownloadStatus.canceled:
        buttons.add(
          FilledButton.icon(
            onPressed: () => notifier.retry(task),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l10n.actionRetry),
          ),
        );
        break;
      case DownloadStatus.completed:
        // APK 文件：系统里最常用的下一步就是安装，放在最前面。
        if (AppLinks.isSupported && isApkFileName(task.fileName)) {
          buttons.add(
            FilledButton.icon(
              onPressed: () => installApkTask(context, ref, task),
              icon: const Icon(Icons.install_mobile_rounded),
              label: Text(l10n.actionInstall),
            ),
          );
        }
        buttons.add(
          AppLinks.isSupported && isApkFileName(task.fileName)
              ? OutlinedButton.icon(
                  onPressed: () => notifier.openFile(task),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(l10n.actionOpen),
                )
              : FilledButton.icon(
                  onPressed: () => notifier.openFile(task),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(l10n.actionOpen),
                ),
        );
        buttons.add(
          OutlinedButton.icon(
            onPressed: () => notifier.shareFile(task),
            icon: const Icon(Icons.ios_share_rounded),
            label: Text(l10n.actionShare),
          ),
        );
        break;
    }

    if (task.isActive) {
      buttons.add(
        OutlinedButton.icon(
          onPressed: () => notifier.cancel(task.id),
          icon: const Icon(Icons.close_rounded),
          label: Text(l10n.actionCancel),
        ),
      );
    }

    return Wrap(spacing: 10, runSpacing: 10, children: buttons);
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.copyable = false,
  });

  final String label;
  final String value;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 92,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          if (copyable)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.copy_rounded, size: 16),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: value));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context).copied,
                      ),
                    ),
                  );
                }
              },
            ),
        ],
      ),
    );
  }
}

class _SegmentRow extends StatelessWidget {
  const _SegmentRow({
    required this.segment,
    required this.localeTag,
    required this.color,
  });

  final DownloadSegment segment;
  final String localeTag;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double ratio = segment.length > 0
        ? (segment.downloaded / segment.length).clamp(0, 1)
        : 0;
    final Color stateColor = switch (segment.status) {
      SegmentStatus.done => const Color(0xFF16A34A),
      SegmentStatus.running => color,
      SegmentStatus.failed => theme.colorScheme.error,
      SegmentStatus.pending => theme.colorScheme.onSurfaceVariant,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: stateColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${segment.index + 1}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: stateColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                Formatters.segmentRange(
                  segment.start,
                  segment.length > 0 ? segment.end : segment.start,
                  locale: localeTag,
                ),
                style: theme.textTheme.labelSmall,
              ),
              const Spacer(),
              Text(
                segment.status.name,
                style: theme.textTheme.labelSmall?.copyWith(color: stateColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: segment.length > 0 ? ratio : null,
              minHeight: 6,
              color: stateColor,
              backgroundColor: stateColor.withValues(alpha: 0.10),
            ),
          ),
        ],
      ),
    );
  }
}
