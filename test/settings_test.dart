import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/core/constants/settings_defaults.dart';
import 'package:github_boost_downloader/data/models/app_settings.dart';

void main() {
  test('defaults are within limits', () {
    const AppSettings settings = AppSettings();
    expect(
      settings.probeConcurrency,
      SettingLimits.probeConcurrencyDefault,
    );
    expect(settings.timeoutSeconds, SettingLimits.timeoutDefaultSeconds);
    expect(settings.threadCount, SettingLimits.threadDefault);
    expect(settings.maxRetries, SettingLimits.retriesDefault);
    expect(settings.themeMode, ThemeModeOption.system);
    expect(settings.languageCode, AppLanguage.system);
  });

  test('fromJson clamps out of range values', () {
    final AppSettings settings = AppSettings.fromJson(<String, dynamic>{
      'probeConcurrency': 99,
      'timeoutSeconds': 1,
      'threadCount': 0,
      'maxRetries': 9,
      'speedLimitKbps': -5,
      'downloadConcurrency': 42,
    });
    expect(settings.probeConcurrency, SettingLimits.probeConcurrencyMax);
    expect(settings.timeoutSeconds, SettingLimits.timeoutMinSeconds);
    expect(settings.threadCount, SettingLimits.threadMin);
    expect(settings.maxRetries, SettingLimits.retriesMax);
    expect(settings.speedLimitKbps, SettingLimits.speedLimitMinKbps);
    expect(
      settings.downloadConcurrency,
      SettingLimits.downloadConcurrencyMax,
    );
  });

  test('json round trip keeps appearance and network options', () {
    const AppSettings settings = AppSettings(
      style: ThemeStyleOption.miuix,
      themeMode: ThemeModeOption.dark,
      paletteId: 'ocean',
      languageCode: AppLanguage.zhHant,
      probeConcurrency: 3,
      timeoutSeconds: 22,
      threadCount: 8,
      maxRetries: 4,
      speedLimitKbps: 2048,
      downloadConcurrency: 2,
    );
    final AppSettings restored = AppSettings.fromJson(settings.toJson());
    expect(restored.style, ThemeStyleOption.miuix);
    expect(restored.themeMode, ThemeModeOption.dark);
    expect(restored.paletteId, 'ocean');
    expect(restored.languageCode, AppLanguage.zhHant);
    expect(restored.probeConcurrency, 3);
    expect(restored.timeoutSeconds, 22);
    expect(restored.threadCount, 8);
    expect(restored.maxRetries, 4);
    expect(restored.speedLimitKbps, 2048);
    expect(restored.downloadConcurrency, 2);
  });

  test('copyWith also clamps', () {
    final AppSettings settings = const AppSettings()
        .copyWith(probeConcurrency: 0, timeoutSeconds: 999);
    expect(settings.probeConcurrency, SettingLimits.probeConcurrencyMin);
    expect(settings.timeoutSeconds, SettingLimits.timeoutMaxSeconds);
  });

  test('seed color follows palette preset', () {
    const AppSettings settings = AppSettings(paletteId: 'mint');
    expect(
      settings.seedColor,
      ThemePalettePreset.byId('mint').seed,
    );
  });

  test('thread count clamps and round trips', () {
    final AppSettings clamped = const AppSettings().copyWith(threadCount: 99);
    expect(clamped.threadCount, SettingLimits.threadMax);
    final AppSettings restored = AppSettings.fromJson(clamped.toJson());
    expect(restored.threadCount, SettingLimits.threadMax);
    expect(restored.toJson().containsKey('segmentCount'), isFalse);
  });

  test('legacy json without threadCount falls back to segmentCount', () {
    final AppSettings legacy = AppSettings.fromJson(<String, dynamic>{
      'segmentCount': 6,
    });
    expect(legacy.threadCount, 6);
  });

  test('browser session is kept by default and can be turned off', () {
    expect(const AppSettings().keepBrowserSession, isTrue);
    final AppSettings off = const AppSettings().copyWith(
      keepBrowserSession: false,
    );
    expect(off.keepBrowserSession, isFalse);
    final AppSettings restored = AppSettings.fromJson(off.toJson());
    expect(restored.keepBrowserSession, isFalse);
    // 旧配置没有该键时按开启处理。
    expect(
      AppSettings.fromJson(<String, dynamic>{}).keepBrowserSession,
      isTrue,
    );
  });

  test('DNS acceleration settings round trip', () {
    const AppSettings defaults = AppSettings();
    expect(defaults.browserDnsAcceleration, isFalse);
    expect(defaults.dohProvider, DohProviderOption.cloudflare);
    expect(defaults.customDohUrl, isNull);

    const AppSettings custom = AppSettings(
      browserDnsAcceleration: true,
      dohProvider: DohProviderOption.custom,
      customDohUrl: 'https://doh.example.com/resolve',
    );
    final AppSettings restored = AppSettings.fromJson(custom.toJson());
    expect(restored.browserDnsAcceleration, isTrue);
    expect(restored.dohProvider, DohProviderOption.custom);
    expect(restored.customDohUrl, 'https://doh.example.com/resolve');

    expect(
      AppSettings.fromJson(<String, dynamic>{'dohProvider': 'unknown'})
          .dohProvider,
      DohProviderOption.cloudflare,
    );
  });

  test('SAF folder can be set and cleared', () {
    final AppSettings withFolder = const AppSettings().copyWith(
      downloadTreeUri: 'content://com.android.externalstorage.documents/tree/primary%3ADownload',
      downloadTreeLabel: 'Download',
    );
    expect(withFolder.downloadTreeUri, isNotNull);
    expect(withFolder.downloadTreeLabel, 'Download');
    final AppSettings cleared = withFolder.copyWith(clearDownloadTree: true);
    expect(cleared.downloadTreeUri, isNull);
    expect(cleared.downloadTreeLabel, isNull);
  });
}
