import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/data/models/mirror.dart';
import 'package:github_boost_downloader/data/repositories/settings_repository.dart';
import 'package:github_boost_downloader/l10n/generated/app_localizations.dart';
import 'package:github_boost_downloader/state/providers.dart';
import 'package:github_boost_downloader/ui/pages/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeMirrors extends MirrorsNotifier {
  @override
  MirrorsState build() => const MirrorsState(mirrors: <Mirror>[]);
}

void main() {
  testWidgets('设置页可以关闭「退出后保留浏览页面」', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsRepository repository = SettingsRepository(
      await SharedPreferences.getInstance(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          mirrorsProvider.overrideWith(_FakeMirrors.new),
        ],
        child: MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final String label = '退出后保留浏览页面';
    expect(find.text(label), findsOneWidget);
    expect(find.text('重新打开应用时恢复上次访问的页面与标签页。'), findsOneWidget);

    final Finder toggle = find.byType(Switch);
    expect(tester.widget<Switch>(toggle).value, isTrue);

    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(toggle).value, isFalse);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_settings_v1'), contains('"keepBrowserSession":false'));
  });
}
