import 'package:flutter/material.dart';

import '../../data/models/download_task.dart';
import '../../l10n/generated/app_localizations.dart';

/// 「发现新版本」弹窗：确认下载最新版本，并选择是否删除旧版本文件。
///
/// 返回 null 表示取消；否则返回「是否删除旧版本」。
Future<bool?> showUpdateDialog(
  BuildContext context, {
  required DownloadTask task,
}) {
  return showDialog<bool>(
    context: context,
    builder: (BuildContext context) => _UpdateDialog(task: task),
  );
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({required this.task});

  final DownloadTask task;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _deleteOld = true;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DownloadTask task = widget.task;
    final String current = task.source.tag ?? task.source.branch ?? '—';
    final String latest = task.latestTag ?? '—';
    final bool hasLocalFile =
        (task.savedUri?.isNotEmpty ?? false) ||
        (task.savePath?.isNotEmpty ?? false);

    return AlertDialog(
      icon: Icon(
        Icons.system_update_alt_rounded,
        color: theme.colorScheme.primary,
      ),
      title: Text(l10n.updateDialogTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.updateDialogBody(current, latest),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 6),
          Text(
            task.fileName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
          if (hasLocalFile) ...<Widget>[
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() => _deleteOld = !_deleteOld),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: <Widget>[
                    Checkbox(
                      value: _deleteOld,
                      onChanged: (bool? value) =>
                          setState(() => _deleteOld = value ?? false),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.updateDeleteOld,
                            style: theme.textTheme.labelLarge,
                          ),
                          Text(
                            l10n.updateDeleteOldHint,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_deleteOld),
          child: Text(l10n.actionUpdate),
        ),
      ],
    );
  }
}
