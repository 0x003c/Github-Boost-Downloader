import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/generated/app_localizations.dart';

/// 用系统默认浏览器打开链接；系统没有可用浏览器时静默忽略。
Future<void> openInSystemBrowser(String url) async {
  final Uri? uri = Uri.tryParse(url);
  if (uri == null) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    // 忽略无法唤起浏览器的异常。
  }
}

/// 内置下载只支持 GitHub 相关域名。
///
/// 遇到其他链接时提示用户，并在确认后改用系统浏览器打开。
Future<bool> confirmExternalDownload(BuildContext context, String url) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final bool? accepted = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      icon: const Icon(Icons.open_in_browser_rounded),
      title: Text(l10n.externalDownloadTitle),
      content: Text(l10n.externalDownloadBody),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.externalDownloadOpen),
        ),
      ],
    ),
  );
  if (accepted != true) return false;
  await openInSystemBrowser(url);
  return true;
}
