import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/data/models/app_settings.dart';
import 'package:github_boost_downloader/data/models/download_source.dart';
import 'package:github_boost_downloader/data/models/download_task.dart';
import 'package:github_boost_downloader/data/models/mirror.dart';
import 'package:github_boost_downloader/download/download_notifier.dart';
import 'package:github_boost_downloader/l10n/generated/app_localizations.dart';
import 'package:github_boost_downloader/state/providers.dart';
import 'package:github_boost_downloader/ui/pages/home_page.dart';
import 'package:github_boost_downloader/ui/theme/app_theme.dart';

class _FakeDownloads extends DownloadNotifier {
  _FakeDownloads(this.initial);

  final DownloadState initial;

  @override
  DownloadState build() => initial;
}

class _FakeMirrors extends MirrorsNotifier {
  @override
  MirrorsState build() =>
      const MirrorsState(mirrors: <Mirror>[]);
}

DownloadTask _completedTask({bool updateAvailable = false}) {
  final DateTime now = DateTime(2026, 1, 1);
  return DownloadTask(
    id: 'task-1',
    fileName: 'demo.apk',
    source: const DownloadSource(
      originalUrl: 'https://github.com/o/r/releases/download/v1.0.0/demo.apk',
      kind: DownloadSourceKind.releaseAsset,
      owner: 'o',
      repo: 'r',
      tag: 'v1.0.0',
      fileName: 'demo.apk',
    ),
    createdAt: now,
    updatedAt: now,
    completedAt: now,
    status: DownloadStatus.completed,
    totalBytes: 1024,
    downloadedBytes: 1024,
    savePath: '/tmp/demo.apk',
    updateAvailable: updateAvailable,
    latestTag: updateAvailable ? 'v2.0.0' : null,
    latestUrl: updateAvailable
        ? 'https://github.com/o/r/releases/download/v2.0.0/demo.apk'
        : null,
  );
}

Future<void> _pumpHome(WidgetTester tester, List<DownloadTask> tasks) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        downloadProvider.overrideWith(
          () => _FakeDownloads(DownloadState(tasks: tasks)),
        ),
        mirrorsProvider.overrideWith(_FakeMirrors.new),
      ],
      child: MaterialApp(
        theme: AppTheme.build(
          settings: const AppSettings(),
          brightness: Brightness.light,
        ),
        locale: const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: HomePage(onOpenBrowser: (String? _) {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('有新版本时列表出现红点与更新按钮，点击弹出更新弹窗', (WidgetTester tester) async {
    await _pumpHome(tester, <DownloadTask>[_completedTask(updateAvailable: true)]);

    expect(find.text('demo.apk'), findsOneWidget);
    expect(find.byTooltip('更新'), findsOneWidget);

    await tester.tap(find.byTooltip('更新'));
    await tester.pumpAndSettle();

    expect(find.text('發現新版本'), findsOneWidget);
    expect(find.text('刪除舊版本檔案'), findsOneWidget);
  });

  testWidgets('没有新版本时显示检查更新按钮', (WidgetTester tester) async {
    await _pumpHome(tester, <DownloadTask>[_completedTask()]);
    expect(find.byTooltip('檢查更新'), findsOneWidget);
    expect(find.byTooltip('更新'), findsNothing);
  });

  testWidgets('长按任务进入多选并显示数量与批量操作', (WidgetTester tester) async {
    await _pumpHome(tester, <DownloadTask>[_completedTask()]);

    await tester.longPress(find.text('demo.apk'));
    await tester.pumpAndSettle();

    expect(find.text('已選取 1 項'), findsOneWidget);
    expect(find.text('全選'), findsOneWidget);
    expect(find.byTooltip('歸檔'), findsOneWidget);
    expect(find.byTooltip('刪除'), findsOneWidget);

    await tester.tap(find.byTooltip('取消選取'));
    await tester.pumpAndSettle();
    expect(find.text('已選取 1 項'), findsNothing);
  });
}
