import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/file_types.dart';
import '../../core/utils/url_utils.dart';
import '../../l10n/generated/app_localizations.dart';

/// 用户确认后的下载请求：只带链接与（可改的）文件名。
class DownloadRequest {
  const DownloadRequest({required this.url, required this.fileName});

  final String url;
  final String fileName;
}

/// 下载选项面板：展示下载链接，并允许重命名。
///
/// 线程数、分段数、保存位置等参数统一在「设置 → 下载」中配置，
/// 这里只做单次下载最常用的两件事：看一眼链接、改个文件名。
Future<DownloadRequest?> showDownloadOptionsSheet(
  BuildContext context, {
  required String url,
  String? suggestedName,
  String? subtitle,
}) {
  return showModalBottomSheet<DownloadRequest>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (BuildContext context) => _DownloadOptionsSheet(
      url: url,
      suggestedName: suggestedName,
      subtitle: subtitle,
    ),
  );
}

class _DownloadOptionsSheet extends ConsumerStatefulWidget {
  const _DownloadOptionsSheet({
    required this.url,
    this.suggestedName,
    this.subtitle,
  });

  final String url;
  final String? suggestedName;
  final String? subtitle;

  @override
  ConsumerState<_DownloadOptionsSheet> createState() =>
      _DownloadOptionsSheetState();
}

class _DownloadOptionsSheetState extends ConsumerState<_DownloadOptionsSheet> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: widget.suggestedName ?? _fallbackName(widget.url),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _fallbackName(String url) {
    final GithubLinkInfo? info = GithubUrlParser.parse(url);
    if (info?.fileName != null && info!.fileName!.isNotEmpty) {
      return info.fileName!;
    }
    final List<String> segments = Uri.parse(url).pathSegments;
    return segments.isEmpty ? 'download.bin' : segments.last;
  }

  void _submit() {
    final String name = sanitizeFileName(_name.text.trim());
    if (name.isEmpty) return;
    Navigator.of(context).pop(
      DownloadRequest(url: widget.url, fileName: name),
    );
  }

  Future<void> _copyLink() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: widget.url));
    messenger.showSnackBar(SnackBar(content: Text(l10n.copied)));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool canSubmit = _name.text.trim().isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.download_for_offline_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.downloadOptionsTitle,
                        style: theme.textTheme.titleLarge,
                      ),
                      if (widget.subtitle != null)
                        Text(
                          widget.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHigh.withValues(
                  alpha: 0.5,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.link_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.downloadOptionsLink,
                          style: theme.textTheme.labelSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.url,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.copyLink,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    onPressed: _copyLink,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => canSubmit ? _submit() : null,
              decoration: InputDecoration(
                labelText: l10n.downloadOptionsFileName,
                prefixIcon: const Icon(Icons.drive_file_rename_outline_rounded),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: canSubmit ? _submit : null,
                    icon: const Icon(Icons.download_rounded),
                    label: Text(l10n.downloadOptionsStart),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
