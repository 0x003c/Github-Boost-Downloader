import 'dart:convert';
import 'dart:ui';

import '../../core/constants/settings_defaults.dart';
import '../../core/net/proxy_config.dart';

enum ThemeStyleOption {
  materialExpressive,
  miuix;

  static ThemeStyleOption fromName(String? name) => ThemeStyleOption.values
      .firstWhere(
        (ThemeStyleOption value) => value.name == name,
        orElse: () => ThemeStyleOption.materialExpressive,
      );
}

enum ThemeModeOption {
  system,
  light,
  dark;

  static ThemeModeOption fromName(String? name) => ThemeModeOption.values
      .firstWhere(
        (ThemeModeOption value) => value.name == name,
        orElse: () => ThemeModeOption.system,
      );
}

/// 内置浏览器 DNS 优选所使用的 DoH 服务。
enum DohProviderOption {
  cloudflare,
  google,
  aliyun,
  custom;

  static DohProviderOption fromName(String? name) =>
      DohProviderOption.values.firstWhere(
        (DohProviderOption value) => value.name == name,
        orElse: () => DohProviderOption.cloudflare,
      );
}

/// 全局设置。所有可调参数集中在此，下载与探测任务开始时读取快照。
class AppSettings {
  const AppSettings({
    this.style = ThemeStyleOption.materialExpressive,
    this.themeMode = ThemeModeOption.system,
    this.paletteId = 'indigo',
    this.customSeed,
    this.useSystemColor = false,
    this.languageCode = AppLanguage.system,
    this.probeConcurrency = SettingLimits.probeConcurrencyDefault,
    this.timeoutSeconds = SettingLimits.timeoutDefaultSeconds,
    this.threadCount = SettingLimits.threadDefault,
    this.maxRetries = SettingLimits.retriesDefault,
    this.speedLimitKbps = SettingLimits.speedLimitDefaultKbps,
    this.downloadConcurrency = SettingLimits.downloadConcurrencyDefault,
    this.saveDirectory,
    this.downloadTreeUri,
    this.downloadTreeLabel,
    this.useMirrorByDefault = true,
    this.keepBrowserSession = true,
    this.browserDnsAcceleration = false,
    this.dohProvider = DohProviderOption.cloudflare,
    this.customDohUrl,
    this.proxy = const ProxyConfig(),
    this.githubToken,
    this.lastMirrorId,
    this.lastProbeAt,
  });

  final ThemeStyleOption style;
  final ThemeModeOption themeMode;
  final String paletteId;
  final int? customSeed;
  final bool useSystemColor;
  final String languageCode;

  final int probeConcurrency;
  final int timeoutSeconds;
  final int maxRetries;

  /// 并行下载线程数；同时作为分段数（线程数 = 分段数）。
  final int threadCount;
  final int speedLimitKbps;
  final int downloadConcurrency;

  final String? saveDirectory;

  /// Android SAF 目录授权（ACTION_OPEN_DOCUMENT_TREE 返回的 content:// 树）。
  final String? downloadTreeUri;

  /// SAF 目录的可读名称，用于设置页展示。
  final String? downloadTreeLabel;

  final bool useMirrorByDefault;

  /// 退出应用后是否保留内置浏览器上次访问的标签页，启动时自动恢复。
  final bool keepBrowserSession;

  /// 内置浏览器是否通过本机代理使用 DoH 优选出来的 GitHub IP。
  final bool browserDnsAcceleration;

  /// DNS 优选使用的 DoH 服务。
  final DohProviderOption dohProvider;

  /// 自定义 DoH JSON 地址（可含 {name} 占位符）。
  final String? customDohUrl;

  final ProxyConfig proxy;
  final String? githubToken;
  final String? lastMirrorId;
  final DateTime? lastProbeAt;

  Duration get timeout => Duration(seconds: timeoutSeconds);

  Color get seedColor {
    if (useSystemColor) return const Color(0xFF5B4BF5);
    final int? custom = customSeed;
    if (custom != null) return Color(custom);
    return ThemePalettePreset.byId(paletteId).seed;
  }

  AppSettings copyWith({
    ThemeStyleOption? style,
    ThemeModeOption? themeMode,
    String? paletteId,
    int? customSeed,
    bool? useSystemColor,
    String? languageCode,
    int? probeConcurrency,
    int? timeoutSeconds,
    int? threadCount,
    int? maxRetries,
    int? speedLimitKbps,
    int? downloadConcurrency,
    String? saveDirectory,
    String? downloadTreeUri,
    String? downloadTreeLabel,
    bool? useMirrorByDefault,
    bool? keepBrowserSession,
    bool? browserDnsAcceleration,
    DohProviderOption? dohProvider,
    String? customDohUrl,
    ProxyConfig? proxy,
    String? githubToken,
    String? lastMirrorId,
    DateTime? lastProbeAt,
    bool clearCustomSeed = false,
    bool clearToken = false,
    bool clearDownloadTree = false,
  }) {
    return AppSettings(
      style: style ?? this.style,
      themeMode: themeMode ?? this.themeMode,
      paletteId: paletteId ?? this.paletteId,
      customSeed: clearCustomSeed ? null : (customSeed ?? this.customSeed),
      useSystemColor: useSystemColor ?? this.useSystemColor,
      languageCode: languageCode ?? this.languageCode,
      probeConcurrency: _clamp(
        probeConcurrency ?? this.probeConcurrency,
        SettingLimits.probeConcurrencyMin,
        SettingLimits.probeConcurrencyMax,
      ),
      timeoutSeconds: _clamp(
        timeoutSeconds ?? this.timeoutSeconds,
        SettingLimits.timeoutMinSeconds,
        SettingLimits.timeoutMaxSeconds,
      ),
      threadCount: _clamp(
        threadCount ?? this.threadCount,
        SettingLimits.threadMin,
        SettingLimits.threadMax,
      ),
      maxRetries: _clamp(
        maxRetries ?? this.maxRetries,
        SettingLimits.retriesMin,
        SettingLimits.retriesMax,
      ),
      speedLimitKbps: _clamp(
        speedLimitKbps ?? this.speedLimitKbps,
        SettingLimits.speedLimitMinKbps,
        SettingLimits.speedLimitMaxKbps,
      ),
      downloadConcurrency: _clamp(
        downloadConcurrency ?? this.downloadConcurrency,
        SettingLimits.downloadConcurrencyMin,
        SettingLimits.downloadConcurrencyMax,
      ),
      saveDirectory: saveDirectory ?? this.saveDirectory,
      downloadTreeUri: clearDownloadTree
          ? null
          : (downloadTreeUri ?? this.downloadTreeUri),
      downloadTreeLabel: clearDownloadTree
          ? null
          : (downloadTreeLabel ?? this.downloadTreeLabel),
      useMirrorByDefault: useMirrorByDefault ?? this.useMirrorByDefault,
      keepBrowserSession: keepBrowserSession ?? this.keepBrowserSession,
      browserDnsAcceleration:
          browserDnsAcceleration ?? this.browserDnsAcceleration,
      dohProvider: dohProvider ?? this.dohProvider,
      customDohUrl: customDohUrl ?? this.customDohUrl,
      proxy: proxy ?? this.proxy,
      githubToken: clearToken ? null : (githubToken ?? this.githubToken),
      lastMirrorId: lastMirrorId ?? this.lastMirrorId,
      lastProbeAt: lastProbeAt ?? this.lastProbeAt,
    );
  }

  static int _clamp(int value, int min, int max) =>
      SettingLimits.clampInt(value, min, max);

  Map<String, dynamic> toJson({bool includeSecrets = false}) {
    return <String, dynamic>{
      'style': style.name,
      'themeMode': themeMode.name,
      'paletteId': paletteId,
      'customSeed': customSeed,
      'useSystemColor': useSystemColor,
      'languageCode': languageCode,
      'probeConcurrency': probeConcurrency,
      'timeoutSeconds': timeoutSeconds,
      'threadCount': threadCount,
      'maxRetries': maxRetries,
      'speedLimitKbps': speedLimitKbps,
      'downloadConcurrency': downloadConcurrency,
      'saveDirectory': saveDirectory,
      'downloadTreeUri': downloadTreeUri,
      'downloadTreeLabel': downloadTreeLabel,
      'useMirrorByDefault': useMirrorByDefault,
      'keepBrowserSession': keepBrowserSession,
      'browserDnsAcceleration': browserDnsAcceleration,
      'dohProvider': dohProvider.name,
      'customDohUrl': customDohUrl,
      'proxy': includeSecrets ? proxy.toJson() : proxy.toJsonSafe(),
      'githubToken': includeSecrets ? githubToken : null,
      'lastMirrorId': lastMirrorId,
      'lastProbeAt': lastProbeAt?.toIso8601String(),
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> proxyJson =
        (json['proxy'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};
    return AppSettings(
      style: ThemeStyleOption.fromName(json['style'] as String?),
      themeMode: ThemeModeOption.fromName(json['themeMode'] as String?),
      paletteId: (json['paletteId'] as String?) ?? 'indigo',
      customSeed: (json['customSeed'] as num?)?.toInt(),
      useSystemColor: (json['useSystemColor'] as bool?) ?? false,
      languageCode: (json['languageCode'] as String?) ?? AppLanguage.system,
      probeConcurrency: _clamp(
        (json['probeConcurrency'] as num?)?.toInt() ??
            SettingLimits.probeConcurrencyDefault,
        SettingLimits.probeConcurrencyMin,
        SettingLimits.probeConcurrencyMax,
      ),
      timeoutSeconds: _clamp(
        (json['timeoutSeconds'] as num?)?.toInt() ??
            SettingLimits.timeoutDefaultSeconds,
        SettingLimits.timeoutMinSeconds,
        SettingLimits.timeoutMaxSeconds,
      ),
      // 兼容旧版本：老配置只有 segmentCount，读入时作为线程数。
      threadCount: _clamp(
        (json['threadCount'] as num?)?.toInt() ??
            (json['segmentCount'] as num?)?.toInt() ??
            SettingLimits.threadDefault,
        SettingLimits.threadMin,
        SettingLimits.threadMax,
      ),
      maxRetries: _clamp(
        (json['maxRetries'] as num?)?.toInt() ?? SettingLimits.retriesDefault,
        SettingLimits.retriesMin,
        SettingLimits.retriesMax,
      ),
      speedLimitKbps: _clamp(
        (json['speedLimitKbps'] as num?)?.toInt() ??
            SettingLimits.speedLimitDefaultKbps,
        SettingLimits.speedLimitMinKbps,
        SettingLimits.speedLimitMaxKbps,
      ),
      downloadConcurrency: _clamp(
        (json['downloadConcurrency'] as num?)?.toInt() ??
            SettingLimits.downloadConcurrencyDefault,
        SettingLimits.downloadConcurrencyMin,
        SettingLimits.downloadConcurrencyMax,
      ),
      saveDirectory: json['saveDirectory'] as String?,
      downloadTreeUri: json['downloadTreeUri'] as String?,
      downloadTreeLabel: json['downloadTreeLabel'] as String?,
      useMirrorByDefault: (json['useMirrorByDefault'] as bool?) ?? true,
      keepBrowserSession: (json['keepBrowserSession'] as bool?) ?? true,
      browserDnsAcceleration:
          (json['browserDnsAcceleration'] as bool?) ?? false,
      dohProvider: DohProviderOption.fromName(json['dohProvider'] as String?),
      customDohUrl: json['customDohUrl'] as String?,
      proxy: ProxyConfig.fromJson(proxyJson),
      githubToken: json['githubToken'] as String?,
      lastMirrorId: json['lastMirrorId'] as String?,
      lastProbeAt: json['lastProbeAt'] is String
          ? DateTime.tryParse(json['lastProbeAt'] as String)
          : null,
    );
  }

  String encode() => jsonEncode(toJson(includeSecrets: false));
}
