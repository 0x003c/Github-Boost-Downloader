import 'package:flutter/material.dart';

/// 各设置项的取值范围与默认值，避免魔法数字散落在 UI 与业务层。
class SettingLimits {
  SettingLimits._();

  static const int probeConcurrencyMin = 1;
  static const int probeConcurrencyMax = 16;
  static const int probeConcurrencyDefault = 6;

  static const int timeoutMinSeconds = 3;
  static const int timeoutMaxSeconds = 60;
  static const int timeoutDefaultSeconds = 10;

  /// 线程数同时决定分段数（线程数 = 分段数）。
  static const int threadMin = 1;
  static const int threadMax = 16;
  static const int threadDefault = 4;

  /// 兼容旧代码的命名：分段规划仍以线程数为准。
  static const int segmentMin = threadMin;
  static const int segmentMax = threadMax;
  static const int segmentDefault = threadDefault;

  static const int retriesMin = 0;
  static const int retriesMax = 5;
  static const int retriesDefault = 2;

  static const int speedLimitMinKbps = 0;
  static const int speedLimitMaxKbps = 51200;
  static const int speedLimitDefaultKbps = 0;

  static const int downloadConcurrencyMin = 1;
  static const int downloadConcurrencyMax = 3;
  static const int downloadConcurrencyDefault = 1;

  static int clampInt(int value, int min, int max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }
}

/// 主题配色预设：种子色驱动整套 M3 配色。
class ThemePalettePreset {
  const ThemePalettePreset({
    required this.id,
    required this.seed,
    required this.labelKey,
  });

  final String id;
  final Color seed;
  final String labelKey;

  static const List<ThemePalettePreset> presets = <ThemePalettePreset>[
    ThemePalettePreset(
      id: 'indigo',
      seed: Color(0xFF5B4BF5),
      labelKey: 'paletteIndigo',
    ),
    ThemePalettePreset(
      id: 'ocean',
      seed: Color(0xFF0EA5E9),
      labelKey: 'paletteOcean',
    ),
    ThemePalettePreset(
      id: 'mint',
      seed: Color(0xFF00C2A8),
      labelKey: 'paletteMint',
    ),
    ThemePalettePreset(
      id: 'sunset',
      seed: Color(0xFFF97316),
      labelKey: 'paletteSunset',
    ),
    ThemePalettePreset(
      id: 'rose',
      seed: Color(0xFFF43F5E),
      labelKey: 'paletteRose',
    ),
    ThemePalettePreset(
      id: 'forest',
      seed: Color(0xFF16A34A),
      labelKey: 'paletteForest',
    ),
  ];

  static ThemePalettePreset byId(String id) {
    return presets.firstWhere(
      (ThemePalettePreset p) => p.id == id,
      orElse: () => presets.first,
    );
  }
}

/// 支持的界面语言（null / system 表示跟随系统）。
class AppLanguage {
  AppLanguage._();

  static const String system = 'system';
  static const String zhHans = 'zh';
  static const String zhHant = 'zh-Hant';
  static const String en = 'en';

  static const List<String> values = <String>[system, zhHans, zhHant, en];
}

/// 内置镜像列表默认值。prefix 以 / 结尾，拼接规则为 `prefix + 原始链接`。
class DefaultMirrors {
  DefaultMirrors._();

  static const List<Map<String, String>> items = <Map<String, String>>[
    <String, String>{'name': 'ghfast', 'prefix': 'https://ghfast.top/'},
    <String, String>{'name': 'gh-proxy', 'prefix': 'https://gh-proxy.com/'},
    <String, String>{'name': 'ghproxy.net', 'prefix': 'https://ghproxy.net/'},
    <String, String>{'name': 'moeyy', 'prefix': 'https://github.moeyy.xyz/'},
    <String, String>{'name': 'gitmirror', 'prefix': 'https://hub.gitmirror.com/'},
    <String, String>{'name': 'llkk', 'prefix': 'https://gh.llkk.cc/'},
    <String, String>{'name': 'ghp.ci', 'prefix': 'https://ghp.ci/'},
  ];

  /// 用于探测镜像连通性的原始链接（体积小、稳定）。
  static const String probeUrl =
      'https://raw.githubusercontent.com/octocat/Hello-World/master/README';
}
