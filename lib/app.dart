import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/utils/url_utils.dart';
import 'data/models/app_settings.dart';
import 'download/download_notifier.dart';
import 'l10n/generated/app_localizations.dart';
import 'platform/app_links.dart';
import 'state/browser_dns_provider.dart';
import 'state/providers.dart';
import 'ui/pages/browser_page.dart';
import 'ui/pages/home_page.dart';
import 'ui/pages/settings_page.dart';
import 'ui/theme/app_theme.dart';
import 'ui/theme/theme_controller.dart';
import 'ui/widgets/download_options_sheet.dart';
import 'ui/widgets/external_download_dialog.dart';

class GitHubBoostApp extends ConsumerWidget {
  const GitHubBoostApp({super.key, this.initialLink});

  final String? initialLink;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final Color? systemSeed = settings.useSystemColor
            ? (lightDynamic?.primary ?? darkDynamic?.primary)
            : null;
        return MaterialApp(
          onGenerateTitle: (BuildContext context) =>
              AppLocalizations.of(context).appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(
            settings: settings,
            brightness: Brightness.light,
            dynamicSeed: systemSeed,
          ),
          darkTheme: AppTheme.build(
            settings: settings,
            brightness: Brightness.dark,
            dynamicSeed: systemSeed,
          ),
          themeMode: ThemeController.toThemeMode(settings.themeMode),
          locale: ThemeController.toLocale(settings.languageCode),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (BuildContext context, Widget? child) {
            final Brightness brightness = Theme.of(context).brightness;
            return MiuixTheme(
              data: AppTheme.miuixThemeData(
                settings: settings,
                brightness: brightness,
                dynamicSeed: systemSeed,
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: RootShell(initialLink: initialLink),
        );
      },
    );
  }
}

/// 底部导航的下载图标：有可更新文件时叠加数量角标。
class _DownloadsIcon extends StatelessWidget {
  const _DownloadsIcon({required this.icon, required this.count});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return Icon(icon);
    return Badge.count(
      count: count,
      backgroundColor: Theme.of(context).colorScheme.error,
      textColor: Theme.of(context).colorScheme.onError,
      child: Icon(icon),
    );
  }
}

class RootShell extends ConsumerStatefulWidget {
  const RootShell({super.key, this.initialLink});

  final String? initialLink;

  @override
  ConsumerState<RootShell> createState() => _RootShellState();
}

class _RootShellState extends ConsumerState<RootShell> {
  late final ValueNotifier<String?> _browserLink;
  final BrowserController _browserController = BrowserController();
  int _index = 0;

  /// 已创建过的页面：首次进入才构建，之后常驻以保留各自的浏览/滚动状态。
  final Set<int> _mounted = <int>{0};

  @override
  void initState() {
    super.initState();
    _browserLink = ValueNotifier<String?>(widget.initialLink);
    // 首次链接需要等第一帧结束（此时才有 Navigator / Overlay）后再弹窗。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final String? initial = widget.initialLink;
      if (initial != null && initial.isNotEmpty) {
        _handleExternalLink(initial);
      }
    });
    AppLinks.linkStream().listen(_handleExternalLink);
    // DNS 优选：已启用时在首次打开 WebView 前就绪本机代理。
    unawaited(ref.read(browserDnsAcceleratorProvider.notifier).applySettings());
  }

  @override
  void dispose() {
    _browserLink.dispose();
    super.dispose();
  }

  /// 外部链接入口：下载类链接直接弹出下载选项，其余在内置浏览器打开。
  Future<void> _handleExternalLink(String link) async {
    if (!mounted) return;
    // 内置下载仅支持 GitHub 相关域名，其他链接提示后交给系统浏览器。
    if (!GithubUrlParser.isDownloadSource(link)) {
      await confirmExternalDownload(context, link);
      return;
    }
    final GithubLinkInfo? info = GithubUrlParser.parse(link);
    final bool downloadable =
        info != null &&
        (info.isDownloadable || info.kind == GithubLinkKind.blob);
    if (!downloadable) {
      _openInBrowser(link);
      return;
    }
    final DownloadRequest? request = await showDownloadOptionsSheet(
      context,
      url: link,
      suggestedName: info.fileName,
      subtitle: info.repositorySlug,
    );
    if (!mounted) return;
    if (request == null) {
      _openInBrowser(link);
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(downloadProvider.notifier)
          .startFromUrl(request.url, fileNameOverride: request.fileName);
      if (!mounted) return;
      _goTo(0);
      messenger.showSnackBar(SnackBar(content: Text(l10n.downloadStarted)));
    } on DownloadStartException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.invalidLink)));
      _openInBrowser(link);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    }
  }

  void _openInBrowser(String link) {
    _browserLink.value = link;
    if (mounted) _goTo(1);
  }

  /// 切换底部页面，并确保目标页面已挂载（挂载后不再销毁）。
  void _goTo(int index) {
    setState(() {
      _index = index;
      _mounted.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = ref.watch(settingsProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool miuix = settings.style == ThemeStyleOption.miuix;
    // 有新版本的文件数：底部「下载」入口上的角标。
    final int updateCount = ref.watch(
      downloadProvider.select((DownloadState s) => s.updateCount),
    );

    final List<Widget> pages = <Widget>[
      HomePage(
        onOpenBrowser: (String? link) {
          if (link != null) _browserLink.value = link;
          _goTo(1);
        },
      ),
      BrowserPage(externalLink: _browserLink, controller: _browserController),
      const SettingsPage(),
    ];

    return PopScope(
      // 只有停留在「下载」页时才允许退出应用，其余页面先就地消费返回。
      canPop: _index == 0,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) return;
        if (_index == 1) {
          // 浏览器：退回网页上一页 → 搜索首页 → 下载页。
          final bool handled = await _browserController.handleBack();
          if (!handled && mounted) _goTo(0);
          return;
        }
        if (_index == 2 && mounted) {
          // 设置：直接回到下载页。
          _goTo(0);
        }
      },
      child: Scaffold(
        // IndexedStack 让访问过的页面常驻：切到下载/设置时浏览器保留网页与标签状态。
        body: IndexedStack(
          index: _index,
          children: <Widget>[
            for (int i = 0; i < pages.length; i++)
              if (_mounted.contains(i)) pages[i] else const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: miuix
            ? MiuixNavigationBar(
                children: <Widget>[
                  MiuixNavigationBarItem(
                    selected: _index == 0,
                    onPressed: () => _goTo(0),
                    icon: _DownloadsIcon(
                      icon: Icons.download_rounded,
                      count: updateCount,
                    ),
                    label: l10n.tabDownloads,
                  ),
                  MiuixNavigationBarItem(
                    selected: _index == 1,
                    onPressed: () => _goTo(1),
                    icon: const Icon(Icons.travel_explore_rounded),
                    label: l10n.tabBrowser,
                  ),
                  MiuixNavigationBarItem(
                    selected: _index == 2,
                    onPressed: () => _goTo(2),
                    icon: const Icon(Icons.tune_rounded),
                    label: l10n.tabSettings,
                  ),
                ],
              )
            : NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: _goTo,
                destinations: <Widget>[
                  NavigationDestination(
                    icon: _DownloadsIcon(
                      icon: Icons.download_outlined,
                      count: updateCount,
                    ),
                    selectedIcon: _DownloadsIcon(
                      icon: Icons.download_rounded,
                      count: updateCount,
                    ),
                    label: l10n.tabDownloads,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.travel_explore_outlined),
                    selectedIcon: const Icon(Icons.travel_explore_rounded),
                    label: l10n.tabBrowser,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.tune_outlined),
                    selectedIcon: const Icon(Icons.tune_rounded),
                    label: l10n.tabSettings,
                  ),
                ],
              ),
      ),
    );
  }
}
