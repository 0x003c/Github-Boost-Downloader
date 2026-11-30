import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/l10n/generated/app_localizations.dart';

/// 校验三语文案都能正确解析，且简体/繁體不会互相串味
/// （历史上有一处硬编码简体文案混进了繁體界面）。
void main() {
  Future<AppLocalizations> load(Locale locale) =>
      AppLocalizations.delegate.load(locale);

  test('zh-Hant 使用繁體文案', () async {
    final AppLocalizations l10n = await load(
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
    );
    final String summary = l10n.taskSummary(3);
    expect(summary, contains('個下載任務'));
    expect(summary.contains('个'), isFalse);
    expect(l10n.settingsTitle, '設定');
  });

  test('zh-Hans 使用简体文案', () async {
    final AppLocalizations l10n = await load(const Locale('zh'));
    expect(l10n.taskSummary(3), contains('个下载任务'));
    expect(l10n.settingsTitle, '设置');
  });

  test('en 文案与占位符替换', () async {
    final AppLocalizations l10n = await load(const Locale('en'));
    expect(l10n.taskSummary(2), contains('2 downloads'));
    expect(l10n.settingsTitle, 'Settings');
  });

  test('所有支持语言都实现全部文案键', () async {
    for (final Locale locale in AppLocalizations.supportedLocales) {
      final AppLocalizations l10n = await load(locale);
      expect(l10n.taskSummary(1), isNotEmpty, reason: '$locale');
      expect(l10n.appTitle, isNotEmpty, reason: '$locale');
      expect(l10n.mirrorCount(1, 2), isNotEmpty, reason: '$locale');
      expect(l10n.actionInstall, isNotEmpty, reason: '$locale');
      expect(l10n.deleteTaskOnly, isNotEmpty, reason: '$locale');
      expect(l10n.deleteTaskAndFile, isNotEmpty, reason: '$locale');
      expect(l10n.installPermissionNeeded, isNotEmpty, reason: '$locale');
      expect(l10n.downloadShort, isNotEmpty, reason: '$locale');
    }
  });

  test('删除与安装文案使用繁體字形', () async {
    final AppLocalizations l10n = await load(
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
    );
    expect(l10n.actionInstall, '安裝');
    expect(l10n.deleteTaskOnly, contains('僅'));
    expect(l10n.deleteTaskAndFile, contains('檔案'));
    expect(l10n.downloadShort, '下載');
  });
}
