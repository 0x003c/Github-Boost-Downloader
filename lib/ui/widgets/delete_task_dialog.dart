import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// 删除任务时用户选择的处理方式。
enum DeleteTaskChoice {
  /// 取消，不做任何操作。
  cancel,

  /// 只删除下载记录，已下载文件保留在磁盘上。
  recordOnly,

  /// 连同已下载文件一起删除。
  recordAndFile,
}

/// 弹出删除确认面板：区分「只删任务」与「连文件一起删」。
///
/// 用底部弹窗而不是对话框：两个选项都需要说明文字，且与下载选项面板观感一致。
Future<DeleteTaskChoice> showDeleteTaskDialog(
  BuildContext context, {
  required String fileName,
  bool hasFile = true,
}) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final DeleteTaskChoice? choice = await showModalBottomSheet<DeleteTaskChoice>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (BuildContext context) {
      final ThemeData theme = Theme.of(context);
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(l10n.actionDelete, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              fileName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            _ChoiceTile(
              icon: Icons.playlist_remove_rounded,
              title: l10n.deleteTaskOnly,
              subtitle: l10n.deleteTaskOnlyHint,
              tint: theme.colorScheme.onSurfaceVariant,
              onTap: () => Navigator.pop(context, DeleteTaskChoice.recordOnly),
            ),
            if (hasFile) ...<Widget>[
              const SizedBox(height: 10),
              _ChoiceTile(
                icon: Icons.delete_forever_rounded,
                title: l10n.deleteTaskAndFile,
                subtitle: l10n.deleteTaskAndFileHint,
                tint: theme.colorScheme.error,
                onTap: () =>
                    Navigator.pop(context, DeleteTaskChoice.recordAndFile),
              ),
            ],
            const SizedBox(height: 14),
            TextButton(
              onPressed: () => Navigator.pop(context, DeleteTaskChoice.cancel),
              child: Text(l10n.cancel),
            ),
          ],
        ),
      );
    },
  );
  return choice ?? DeleteTaskChoice.cancel;
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: tint.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: <Widget>[
              Icon(icon, color: tint, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(color: tint),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: tint.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
