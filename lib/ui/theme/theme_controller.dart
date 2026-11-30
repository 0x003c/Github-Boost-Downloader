import 'package:flutter/material.dart';

import '../../core/constants/settings_defaults.dart';
import '../../data/models/app_settings.dart';

/// 设置到 Flutter 主题/语言参数的映射，集中管理避免散落。
class ThemeController {
  ThemeController._();

  static ThemeMode toThemeMode(ThemeModeOption option) {
    switch (option) {
      case ThemeModeOption.system:
        return ThemeMode.system;
      case ThemeModeOption.light:
        return ThemeMode.light;
      case ThemeModeOption.dark:
        return ThemeMode.dark;
    }
  }

  static Locale? toLocale(String languageCode) {
    switch (languageCode) {
      case AppLanguage.zhHans:
        return const Locale('zh');
      case AppLanguage.zhHant:
        return const Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
        );
      case AppLanguage.en:
        return const Locale('en');
      default:
        return null;
    }
  }

  static String localeTag(Locale? locale) {
    if (locale == null) return 'system';
    if (locale.languageCode == 'zh') {
      return locale.scriptCode == 'Hant' ? AppLanguage.zhHant : AppLanguage.zhHans;
    }
    return locale.languageCode;
  }
}
