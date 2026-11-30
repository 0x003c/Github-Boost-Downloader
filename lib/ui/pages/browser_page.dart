import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/url_utils.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/browser_session.dart';
import '../../download/download_notifier.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../services/browser_dns_accelerator.dart';
import '../../state/browser_dns_provider.dart';
import '../../state/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/download_options_sheet.dart';
import '../widgets/external_download_dialog.dart';

/// GitHub 搜索范围。
enum _SearchType {
  repositories('repositories'),
  code('code'),
  issues('issues');

  const _SearchType(this.value);

  /// github.com/search 的 type 参数。
  final String value;
}

/// 下拉刷新脚本：页面在顶部时向下拖动超过阈值即回调 Flutter 侧刷新。
const String _pullRefreshScript = r'''
(function () {
  if (window.__gbdPullBound) { return; }
  window.__gbdPullBound = true;
  // 点击网页内容时通知 Flutter 收起地址栏键盘。
  document.addEventListener('touchstart', function () {
    try { window.flutter_inappwebview.callHandler('gbdBlurInput'); } catch (_) {}
  }, { passive: true });
  var startY = null;
  var armed = false;
  function notify(name, value) {
    try {
      window.flutter_inappwebview.callHandler(
        name,
        value === undefined ? [] : [value],
      );
    } catch (_) {}
  }
  function atTop() {
    return (window.scrollY || document.documentElement.scrollTop || 0) <= 0;
  }
  document.addEventListener('touchstart', function (e) {
    if (e.touches.length !== 1) { return; }
    startY = atTop() ? e.touches[0].clientY : null;
    armed = false;
  }, { passive: true });
  document.addEventListener('touchmove', function (e) {
    if (startY === null || e.touches.length !== 1) { return; }
    var dy = e.touches[0].clientY - startY;
    if (!armed && dy > 0) {
      notify('gbdPullMove', Math.min(dy / 110, 1));
    }
    if (!armed && dy > 110) {
      armed = true;
      notify('gbdPullRefresh');
    }
  }, { passive: true });
  function endPull() {
    startY = null;
    armed = false;
    notify('gbdPullEnd');
  }
  document.addEventListener('touchend', endPull, { passive: true });
  document.addEventListener('touchcancel', endPull, { passive: true });
})();
''';

/// 单个标签页的可变状态（每个标签独立持有自己的 WebView）。
class _TabState {
  _TabState({this.originalUrl, required this.id}) : title = '';

  final String id;

  /// 当前地址；为 null 时展示居中的搜索首页。
  String? originalUrl;
  String title;
  InAppWebViewController? controller;
  bool loading = false;
  double progress = 0;
  bool canGoBack = false;
  bool canGoForward = false;
  String? errorMessage;

  /// 代理配置变化后自增，用来重建 WebView 让新代理生效。
  int generation = 0;

  bool get isSearchHome => originalUrl == null;

  String displayTitle(String fallback) {
    if (title.trim().isNotEmpty) return title.trim();
    final String? url = originalUrl;
    if (url == null) return fallback;
    final Uri? uri = Uri.tryParse(url);
    return uri?.host.isNotEmpty == true ? uri!.host : url;
  }
}

/// 让外层（RootShell）驱动浏览器页的返回行为。
///
/// 浏览器页常驻在 IndexedStack 中，返回键由外层统一分发：
/// 网页可后退时后退，否则回到搜索首页，再往前退才离开浏览器。
class BrowserController {
  _BrowserPageState? _state;

  void _attach(_BrowserPageState state) => _state = state;

  void _detach(_BrowserPageState state) {
    if (identical(_state, state)) _state = null;
  }

  /// 处理一次返回。返回 false 表示已在搜索首页，需要由调用方继续向上处理。
  Future<bool> handleBack() async => await _state?.handleBack() ?? false;
}

class BrowserPage extends ConsumerStatefulWidget {
  const BrowserPage({super.key, required this.externalLink, this.controller});

  final ValueListenable<String?> externalLink;

  /// 外层用于分发返回键；为 null 时由页面自身处理。
  final BrowserController? controller;

  @override
  ConsumerState<BrowserPage> createState() => _BrowserPageState();
}

class _BrowserPageState extends ConsumerState<BrowserPage> {
  final TextEditingController _address = TextEditingController();
  final TextEditingController _query = TextEditingController();

  /// 标签页列表；始终至少有一个。
  final List<_TabState> _tabs = <_TabState>[];
  int _active = 0;
  int _tabSeed = 0;
  _SearchType _searchType = _SearchType.repositories;

  /// 顶部导航（标签条 + 地址栏 + 加速开关）是否可见，随网页滚动自动隐藏。
  bool _chromeVisible = true;

  /// 上一次滚动位置；为 null 表示需要以当前滚动位置重建基准。
  int? _lastScrollY;

  /// 最近一次切换顶部导航的时间，用于屏蔽布局变化带来的滚动抖动。
  DateTime? _chromeToggledAt;

  /// 切换顶部导航后的静默时间：布局重排引发的滚动回调在这段时间内被忽略。
  static const int _chromeToggleCooldownMs = 420;

  /// 网页下拉刷新进度（0~1）与刷新中状态，用于显示顶部旋转指示器。
  double _pullProgress = 0;
  bool _pullRefreshing = false;

  _TabState get _tab => _tabs[_active];

  bool get _webViewSupported =>
      !kIsWeb &&
      (Platform.isAndroid ||
          Platform.isIOS ||
          Platform.isMacOS ||
          Platform.isWindows);

  @override
  void initState() {
    super.initState();
    final AppSettings settings = ref.read(settingsProvider);
    final String? initial = widget.externalLink.value;
    if (initial != null && initial.isNotEmpty) {
      // 外部链接优先：本次启动直接打开它，不再恢复旧标签页。
      _tabs.add(_TabState(id: 'tab-${_tabSeed++}', originalUrl: initial));
    } else if (settings.keepBrowserSession) {
      _restoreSession();
    }
    if (_tabs.isEmpty) {
      _tabs.add(_TabState(id: 'tab-${_tabSeed++}'));
    }
    _syncAddress();
    widget.externalLink.addListener(_onExternalLink);
    if (!settings.keepBrowserSession) {
      unawaited(ref.read(browserSessionRepositoryProvider).clear());
    }
    if (settings.browserDnsAcceleration) {
      unawaited(
        ref.read(browserDnsAcceleratorProvider.notifier).ensureRunning(),
      );
    }
    widget.controller?._attach(this);
  }

  /// 用上次退出前保存的标签页恢复浏览状态，没有记录时保持单个搜索首页。
  void _restoreSession() {
    final BrowserSession session = ref.read(initialBrowserSessionProvider);
    for (final String? url in session.urls) {
      _tabs.add(_TabState(id: 'tab-${_tabSeed++}', originalUrl: url));
    }
    if (_tabs.isEmpty) return;
    final int active = session.activeIndex;
    _active = active >= 0 && active < _tabs.length ? active : 0;
  }

  /// 让持久化的会话与当前标签页保持一致；关闭开关时清掉旧记录。
  void _persistSession() {
    if (!ref.read(settingsProvider).keepBrowserSession) {
      unawaited(ref.read(browserSessionRepositoryProvider).clear());
      return;
    }
    unawaited(
      ref
          .read(browserSessionRepositoryProvider)
          .save(
            BrowserSession(
              urls: <String?>[
                for (final _TabState tab in _tabs) tab.originalUrl,
              ],
              activeIndex: _active,
            ),
          ),
    );
  }

  @override
  void dispose() {
    widget.controller?._detach(this);
    widget.externalLink.removeListener(_onExternalLink);
    _address.dispose();
    _query.dispose();
    super.dispose();
  }

  /// 返回键处理：先退回网页上一页，没有可后退的历史时回到搜索首页。
  ///
  /// 返回 false 表示已经在搜索首页，交由外层切换到底部「下载」页。
  Future<bool> handleBack() async {
    if (_tab.isSearchHome) return false;
    final InAppWebViewController? controller = _tab.controller;
    final bool canGoBack = controller != null && await controller.canGoBack();
    if (canGoBack) {
      await controller.goBack();
      return true;
    }
    _backToSearch();
    return true;
  }

  void _onExternalLink() {
    final String? link = widget.externalLink.value;
    if (link == null || link.isEmpty) return;
    setState(() {
      _tab.originalUrl = link;
      _tab.errorMessage = null;
      _syncAddress();
    });
    _showChrome();
    _loadTab(_tab);
    _persistSession();
  }

  void _syncAddress() {
    final String? url = _tab.originalUrl;
    _address.text = url ?? '';
  }

  GithubLinkInfo? get _linkInfo => _tab.originalUrl == null
      ? null
      : GithubUrlParser.parse(_tab.originalUrl!);

  bool get _isDownloadable {
    final GithubLinkInfo? info = _linkInfo;
    return info != null &&
        (info.isDownloadable || info.kind == GithubLinkKind.blob);
  }

  String _resolveUrl(String input) {
    final GithubLinkInfo? info = GithubUrlParser.parse(input);
    if (info == null) {
      return input.startsWith('http') ? input : 'https://$input';
    }
    final bool downloadable =
        info.isDownloadable || info.kind == GithubLinkKind.blob;
    // 镜像通道与 DNS 优选叠加：页面走优选 IP，可下载链接仍交给镜像加速。
    if (!downloadable) return info.originalUrl;
    final MirrorsState mirrors = ref.read(mirrorsProvider);
    final String? prefix = mirrors.best?.prefix;
    if (prefix == null || prefix.isEmpty) return info.originalUrl;
    final String target =
        GithubUrlParser.toRawDownloadUrl(info) ?? info.originalUrl;
    return GithubUrlParser.applyMirror(target, prefix);
  }

  _TabState _newTab({String? url}) {
    final _TabState tab = _TabState(id: 'tab-${_tabSeed++}', originalUrl: url);
    _tabs.add(tab);
    _active = _tabs.length - 1;
    _syncAddress();
    return tab;
  }

  void _openNewTab() {
    setState(() {
      _newTab();
      _query.clear();
    });
    _persistSession();
  }

  void _selectTab(int index) {
    if (index == _active || index < 0 || index >= _tabs.length) return;
    setState(() {
      _active = index;
      _syncAddress();
    });
    _showChrome();
    _persistSession();
  }

  void _closeTab(int index) {
    if (index < 0 || index >= _tabs.length) return;
    setState(() {
      _tabs.removeAt(index);
      if (_tabs.isEmpty) {
        _newTab();
      } else if (_active >= _tabs.length) {
        _active = _tabs.length - 1;
      } else if (index < _active) {
        _active -= 1;
      }
      _syncAddress();
    });
    _persistSession();
  }

  /// 拼接 GitHub 搜索链接并在当前标签页打开。
  void _search() {
    final String term = _query.text.trim();
    if (term.isEmpty) return;
    final Uri uri = Uri.https('github.com', '/search', <String, String>{
      'q': term,
      'type': _searchType.value,
    });
    setState(() {
      _tab.originalUrl = uri.toString();
      _tab.errorMessage = null;
      _syncAddress();
    });
    _loadTab(_tab);
    _persistSession();
  }

  Future<void> _submit(String? value) async {
    final String text = (value ?? _address.text).trim();
    if (text.isEmpty) return;
    setState(() {
      _tab.originalUrl = text;
      _tab.errorMessage = null;
      _syncAddress();
    });
    _showChrome();
    _loadTab(_tab);
    _persistSession();
  }

  void _backToSearch() {
    FocusScope.of(context).unfocus();
    setState(() {
      _tab.originalUrl = null;
      _tab.title = '';
      _tab.errorMessage = null;
      _tab.loading = false;
      _syncAddress();
    });
    _persistSession();
  }

  void _loadTab(_TabState tab) {
    final String? url = tab.originalUrl;
    if (url == null) return;
    final InAppWebViewController? controller = tab.controller;
    if (controller == null) return;
    controller.loadUrl(urlRequest: URLRequest(url: WebUri(_resolveUrl(url))));
  }

  Future<void> _reloadTab(_TabState tab) async {
    final InAppWebViewController? controller = tab.controller;
    if (controller == null) {
      _loadTab(tab);
      return;
    }
    await controller.reload();
  }

  /// 点击 GitHub 下载类链接时弹出下载选项。
  Future<void> _offerDownload(String url, {String? suggestedName}) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final GithubLinkInfo? info = GithubUrlParser.parse(url);
    final DownloadRequest? request = await showDownloadOptionsSheet(
      context,
      url: url,
      suggestedName: suggestedName ?? info?.fileName,
      subtitle: info?.repositorySlug,
    );
    if (request == null) return;
    try {
      await ref
          .read(downloadProvider.notifier)
          .startFromUrl(request.url, fileNameOverride: request.fileName);
      messenger.showSnackBar(SnackBar(content: Text(l10n.downloadStarted)));
    } on DownloadStartException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.invalidLink)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    }
  }

  /// 当前页面（例如 release 资产）直接走下载选项。
  Future<void> _downloadCurrent() async {
    final String? url = _tab.originalUrl;
    if (url == null) return;
    await _offerDownload(url, suggestedName: _linkInfo?.fileName);
  }

  Future<void> _openExternal() async {
    final String? value = _tab.originalUrl;
    if (value == null) return;
    final Uri? uri = Uri.tryParse(value);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// 切换加速模式：DNS 优选 + 镜像通道叠加，重新加载当前页面使其生效。
  Future<void> _toggleBoostMode(bool value) async {
    await ref
        .read(settingsProvider.notifier)
        .patch((AppSettings s) => s.copyWith(browserDnsAcceleration: value));
    await ref.read(browserDnsAcceleratorProvider.notifier).applySettings();
    if (!mounted) return;
    if (_webViewSupported && !_tab.isSearchHome) {
      // WebView 的代理配置在创建时读取，重建一次才能让加速代理生效。
      setState(() {
        _tab.controller = null;
        _tab.generation += 1;
      });
    }
  }

  /// 网页滚动时自动收起/展开顶部导航。
  ///
  /// 顶部导航隐藏会改变 WebView 的可视高度并触发重新布局，重新布局又会
  /// 抛出一次滚动回调；若直接按 delta 判断，就会在「收起 → 位置跳变 →
  /// 展开 → 位置跳变」之间反复横跳，表现为标题栏持续闪烁。
  /// 因此切换后的一小段时间内只重建基准，不再响应滚动。
  void _handleScroll(_TabState tab, int y) {
    if (!identical(tab, _tab) || tab.isSearchHome) return;
    final int? last = _lastScrollY;
    _lastScrollY = y;
    if (last == null) return;
    if (_chromeToggledAt != null &&
        DateTime.now().difference(_chromeToggledAt!).inMilliseconds <
            _chromeToggleCooldownMs) {
      return;
    }
    if (y <= 8) {
      _setChromeVisible(true);
      return;
    }
    final int delta = y - last;
    if (delta.abs() < 24) return;
    _setChromeVisible(delta < 0);
  }

  void _setChromeVisible(bool visible) {
    if (_chromeVisible == visible) return;
    _chromeToggledAt = DateTime.now();
    setState(() => _chromeVisible = visible);
  }

  void _showChrome() {
    // 切换标签或输入新地址后重新建立滚动基准，避免用旧偏移算出巨大的 delta。
    _lastScrollY = null;
    _chromeToggledAt = null;
    if (!_chromeVisible) setState(() => _chromeVisible = true);
  }

  @override
  Widget build(BuildContext context) {
    final bool chrome = _chromeVisible || _tab.isSearchHome;
    return Scaffold(
      // 点击输入框以外的区域自动收起键盘。
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: <Widget>[
              Column(
                children: <Widget>[
                  AnimatedSize(
                    duration: AppTheme.fastMotion,
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: chrome
                        ? Column(
                            children: <Widget>[
                              if (_tabs.length > 1) _buildTabStrip(context),
                              _buildToolbar(context),
                              _buildStatusRow(context),
                              AnimatedContainer(
                                duration: AppTheme.fastMotion,
                                height: _tab.loading ? 2 : 0,
                                child: LinearProgressIndicator(
                                  value: _tab.progress == 0
                                      ? null
                                      : _tab.progress,
                                  minHeight: 2,
                                ),
                              ),
                            ],
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                  Expanded(
                    child: IndexedStack(
                      index: _active,
                      children: <Widget>[
                        for (final _TabState tab in _tabs) _buildTabBody(tab),
                      ],
                    ),
                  ),
                  if (_isDownloadable && !_tab.isSearchHome)
                    _DownloadBanner(
                      fileName: _linkInfo?.fileName ?? (_tab.originalUrl ?? ''),
                      label: AppLocalizations.of(context).browserDownloadBanner,
                      action: AppLocalizations.of(context).browserDownloadNow,
                      onDownload: _downloadCurrent,
                      onExternal: _openExternal,
                    ),
                ],
              ),
              // 网页下拉刷新指示：与下载页探测时的旋转刷新图标保持一致。
              if (_pullProgress > 0 || _pullRefreshing)
                Positioned(
                  top: chrome ? (_tabs.length > 1 ? 190 : 150) : 12,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHigh,
                        shape: BoxShape.circle,
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          value: _pullRefreshing ? null : _pullProgress,
                        ),
                      ),
                    ),
                  ),
                ),
              // 顶部收起后保留一小块热区，点击即可唤回地址栏。
              if (!chrome)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _showChrome,
                    child: const SizedBox(height: 24),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Chrome 式标签条：可横向滚动的页签 + 新建按钮。
  Widget _buildTabStrip(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Container(
      height: 46,
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Row(
        children: <Widget>[
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _tabs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (BuildContext context, int index) {
                final _TabState tab = _tabs[index];
                final bool selected = index == _active;
                return GestureDetector(
                  onTap: () => _selectTab(index),
                  child: AnimatedContainer(
                    duration: AppTheme.fastMotion,
                    constraints: const BoxConstraints(maxWidth: 200),
                    padding: const EdgeInsets.fromLTRB(14, 0, 6, 0),
                    decoration: BoxDecoration(
                      color: selected
                          ? theme.colorScheme.primaryContainer
                          : theme.colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            tab.displayTitle(l10n.browserNewTab),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: selected
                                  ? theme.colorScheme.onPrimaryContainer
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.browserCloseTab,
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          padding: EdgeInsets.zero,
                          iconSize: 16,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => _closeTab(index),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: l10n.browserNewTab,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add_rounded, size: 20),
            onPressed: _openNewTab,
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool hasWeb = !_tab.isSearchHome;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
      child: Row(
        children: <Widget>[
          IconButton(
            tooltip: l10n.browserBackToSearch,
            icon: const Icon(Icons.home_rounded),
            onPressed: hasWeb ? _backToSearch : null,
          ),
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _tab.canGoBack
                ? () async {
                    await _tab.controller?.goBack();
                  }
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: _tab.canGoForward
                ? () async {
                    await _tab.controller?.goForward();
                  }
                : null,
          ),
          Expanded(
            child: TextField(
              controller: _address,
              onTap: () => _address.selection = TextSelection(
                baseOffset: 0,
                extentOffset: _address.text.length,
              ),
              onSubmitted: _submit,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
              decoration: InputDecoration(
                isDense: true,
                hintText: l10n.browserHint,
                prefixIcon: const Icon(Icons.link_rounded, size: 18),
                suffixIcon: IconButton(
                  icon: Icon(
                    _tab.loading ? Icons.close_rounded : Icons.refresh_rounded,
                    size: 18,
                  ),
                  onPressed: _tab.loading
                      ? () => _tab.controller?.stopLoading()
                      : () => _reloadTab(_tab),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: l10n.browserTabs,
            icon: _TabCounter(count: _tabs.length),
            onPressed: _showTabSwitcher,
          ),
          const SizedBox(width: 2),
          IconButton.filled(
            icon: const Icon(Icons.arrow_forward_rounded, size: 20),
            onPressed: () => _submit(null),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final DownloadState state = ref.watch(downloadProvider);
    final DnsAccelerationState dns = ref.watch(browserDnsAcceleratorProvider);
    final bool boost = ref.watch(
      settingsProvider.select((AppSettings s) => s.browserDnsAcceleration),
    );
    final int active = state.activeTasks.length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.bolt_rounded,
            size: 16,
            color: boost ? theme.colorScheme.primary : theme.disabledColor,
          ),
          const SizedBox(width: 6),
          Text(
            l10n.browserBoostMode,
            style: theme.textTheme.labelSmall?.copyWith(
              color: boost ? null : theme.disabledColor,
            ),
          ),
          if (dns.busy)
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          Switch.adaptive(value: boost, onChanged: _toggleBoostMode),
          const Spacer(),
          if (active > 0)
            Text(
              '${l10n.sectionActive} $active',
              style: theme.textTheme.labelSmall,
            ),
        ],
      ),
    );
  }

  Widget _buildTabBody(_TabState tab) {
    if (tab.isSearchHome) {
      return _buildSearchHome(context);
    }
    final String url = tab.originalUrl!;
    if (!_webViewSupported) {
      return _UnsupportedWebView(
        url: url,
        hint: AppLocalizations.of(context).browserWebUnsupported,
        onOpen: _openExternal,
      );
    }
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Stack(
        children: <Widget>[
          InAppWebView(
            key: ValueKey<String>('${tab.id}-${tab.generation}'),
            initialUrlRequest: URLRequest(url: WebUri(_resolveUrl(url))),
            initialSettings: InAppWebViewSettings(
              javaScriptEnabled: true,
              mediaPlaybackRequiresUserGesture: false,
              transparentBackground: false,
              supportZoom: true,
            ),
            // 内容上划时收起顶部导航，下滑或回到顶部时展开。
            onScrollChanged: (InAppWebViewController controller, int x, int y) {
              _handleScroll(tab, y);
            },
            onWebViewCreated: (InAppWebViewController controller) {
              tab.controller = controller;
              controller.addJavaScriptHandler(
                handlerName: 'gbdPullMove',
                callback: (List<dynamic> args) {
                  if (!mounted || _pullRefreshing) return null;
                  final num value = args.isNotEmpty && args.first is num
                      ? args.first as num
                      : 0;
                  setState(() => _pullProgress = value.clamp(0, 1).toDouble());
                  return null;
                },
              );
              controller.addJavaScriptHandler(
                handlerName: 'gbdPullEnd',
                callback: (List<dynamic> args) {
                  if (mounted && !_pullRefreshing && _pullProgress != 0) {
                    setState(() => _pullProgress = 0);
                  }
                  return null;
                },
              );
              controller.addJavaScriptHandler(
                handlerName: 'gbdPullRefresh',
                callback: (List<dynamic> args) {
                  if (mounted) setState(() => _pullRefreshing = true);
                  _reloadTab(tab);
                  return null;
                },
              );
              controller.addJavaScriptHandler(
                handlerName: 'gbdBlurInput',
                callback: (List<dynamic> args) {
                  if (mounted) FocusScope.of(context).unfocus();
                  return null;
                },
              );
            },
            // release 资产、源码归档等链接直接交给下载选项面板。
            shouldOverrideUrlLoading:
                (
                  InAppWebViewController controller,
                  NavigationAction action,
                ) async {
                  final Uri? uri = action.request.url;
                  if (uri == null) return NavigationActionPolicy.ALLOW;
                  final String value = uri.toString();
                  final GithubLinkInfo? info = GithubUrlParser.parse(value);
                  if (info != null &&
                      (info.isDownloadable ||
                          info.kind == GithubLinkKind.archive)) {
                    await _offerDownload(value, suggestedName: info.fileName);
                    return NavigationActionPolicy.CANCEL;
                  }
                  return NavigationActionPolicy.ALLOW;
                },
            onDownloadStartRequest:
                (
                  InAppWebViewController controller,
                  DownloadStartRequest request,
                ) async {
                  final String value = request.url.toString();
                  if (value.isEmpty) return;
                  // 内置下载只支持 GitHub 域名，其他站点的文件交给系统浏览器。
                  if (!GithubUrlParser.isDownloadSource(value)) {
                    await confirmExternalDownload(context, value);
                    return;
                  }
                  await _offerDownload(
                    value,
                    suggestedName: request.suggestedFilename,
                  );
                },
            onTitleChanged: (InAppWebViewController controller, String? title) {
              if (title == null || title.trim().isEmpty) return;
              setState(() => tab.title = title.trim());
            },
            onUpdateVisitedHistory:
                (
                  InAppWebViewController controller,
                  WebUri? webUri,
                  bool? isReload,
                ) {
                  final String? value = webUri?.toString();
                  if (value == null || value.isEmpty) return;
                  final String? mirrorHost = ref
                      .read(mirrorsProvider)
                      .best
                      ?.prefix;
                  final bool isMirrored =
                      mirrorHost != null && value.startsWith(mirrorHost);
                  if (!isMirrored &&
                      !value.startsWith('about:') &&
                      GithubUrlParser.parse(value) != null) {
                    setState(() {
                      tab.originalUrl = value;
                      if (identical(tab, _tab)) _syncAddress();
                    });
                    _persistSession();
                  }
                },
            onLoadStart: (InAppWebViewController controller, WebUri? webUri) {
              setState(() {
                tab.loading = true;
                tab.progress = 0;
                tab.errorMessage = null;
              });
            },
            onLoadStop:
                (InAppWebViewController controller, WebUri? webUri) async {
                  setState(() {
                    tab.loading = false;
                    tab.errorMessage = null;
                    _pullRefreshing = false;
                    _pullProgress = 0;
                  });
                  await _refreshNavState(tab);
                  await controller.evaluateJavascript(
                    source: _pullRefreshScript,
                  );
                },
            onProgressChanged:
                (InAppWebViewController controller, int progress) {
                  setState(() => tab.progress = progress / 100);
                },
            onReceivedError:
                (
                  InAppWebViewController controller,
                  WebResourceRequest request,
                  WebResourceError error,
                ) {
                  // 只有主文档失败才整页降级为占位页，图片等子资源失败忽略。
                  if (request.isForMainFrame != true) return;
                  setState(() {
                    tab.loading = false;
                    tab.errorMessage = error.description;
                  });
                },
          ),
          if (tab.errorMessage != null)
            Positioned.fill(
              child: ColoredBox(
                color: Theme.of(context).colorScheme.surface,
                child: _ErrorView(
                  url: url,
                  message: tab.errorMessage ?? '',
                  title: AppLocalizations.of(context).browserErrorTitle,
                  hint: AppLocalizations.of(context).browserErrorHint,
                  retryLabel: AppLocalizations.of(context).browserRetry,
                  onRetry: () {
                    setState(() => tab.errorMessage = null);
                    _reloadTab(tab);
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _refreshNavState(_TabState tab) async {
    final bool back = await tab.controller?.canGoBack() ?? false;
    final bool forward = await tab.controller?.canGoForward() ?? false;
    if (!mounted) return;
    setState(() {
      tab.canGoBack = back;
      tab.canGoForward = forward;
    });
  }

  Future<void> _showTabSwitcher() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int? picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (BuildContext context) {
        final ThemeData theme = Theme.of(context);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(l10n.browserTabs, style: theme.textTheme.titleLarge),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      _openNewTab();
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l10n.browserNewTab),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (int i = 0; i < _tabs.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  selected: i == _active,
                  leading: Icon(
                    _tabs[i].isSearchHome
                        ? Icons.search_rounded
                        : Icons.public_rounded,
                  ),
                  title: Text(
                    _tabs[i].displayTitle(l10n.browserNewTab),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    _tabs[i].originalUrl ?? l10n.browserSearchTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: IconButton(
                    tooltip: l10n.browserCloseTab,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => _closeTab(i),
                  ),
                  onTap: () => Navigator.of(context).pop(i),
                ),
            ],
          ),
        );
      },
    );
    if (picked != null) _selectTab(picked);
  }

  Widget _buildSearchHome(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        theme.colorScheme.primary,
                        theme.colorScheme.tertiary,
                      ],
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.28,
                        ),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.travel_explore_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.browserSearchTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.browserSearchHint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 26),
              TextField(
                controller: _query,
                onTap: () => _query.selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: _query.text.length,
                ),
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: l10n.browserSearchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    tooltip: l10n.browserSearchButton,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    onPressed: _query.text.trim().isEmpty ? null : _search,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: <Widget>[
                  for (final _SearchType type in _SearchType.values)
                    ChoiceChip(
                      label: Text(_searchTypeLabel(l10n, type)),
                      selected: _searchType == type,
                      onSelected: (_) => setState(() => _searchType = type),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              Center(
                child: Text(
                  l10n.browserPullRefreshHint,
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _searchTypeLabel(AppLocalizations l10n, _SearchType type) {
    switch (type) {
      case _SearchType.code:
        return l10n.searchTypeCode;
      case _SearchType.repositories:
        return l10n.searchTypeRepositories;
      case _SearchType.issues:
        return l10n.searchTypeIssues;
    }
  }
}

/// 工具条上的标签页数量小方块（Chrome 风格）。
class _TabCounter extends StatelessWidget {
  const _TabCounter({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        border: Border.all(
          color: theme.colorScheme.onSurfaceVariant,
          width: 1.6,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      alignment: Alignment.center,
      child: Text(
        '$count',
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// 主文档加载失败时的占位页（替代 WebView 默认错误页）。
class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.url,
    required this.message,
    required this.title,
    required this.hint,
    required this.retryLabel,
    required this.onRetry,
  });

  final String url;
  final String message;
  final String title;
  final String hint;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    theme.colorScheme.errorContainer,
                    theme.colorScheme.surfaceContainerHighest,
                  ],
                ),
              ),
              child: Icon(
                Icons.wifi_off_rounded,
                size: 42,
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: const BoxConstraints(maxWidth: 420),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: <Widget>[
                  Text(
                    url,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _DownloadBanner extends StatelessWidget {
  const _DownloadBanner({
    required this.fileName,
    required this.label,
    required this.action,
    required this.onDownload,
    required this.onExternal,
  });

  final String fileName;
  final String label;
  final String action;
  final VoidCallback onDownload;
  final VoidCallback onExternal;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: <Color>[
            theme.colorScheme.primaryContainer,
            theme.colorScheme.tertiaryContainer,
          ],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: 0.20),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.download_for_offline_rounded,
            color: theme.colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.open_in_new_rounded,
              color: theme.colorScheme.onPrimaryContainer,
            ),
            onPressed: onExternal,
          ),
          FilledButton(
            onPressed: onDownload,
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              minimumSize: const Size(0, 40),
            ),
            child: Text(action),
          ),
        ],
      ),
    );
  }
}

class _UnsupportedWebView extends StatelessWidget {
  const _UnsupportedWebView({
    required this.url,
    required this.hint,
    required this.onOpen,
  });

  final String url;
  final String hint;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primary.withValues(alpha: 0.10),
              ),
              child: Icon(
                Icons.public_off_rounded,
                size: 40,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 6),
            Text(
              url,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text(url),
            ),
          ],
        ),
      ),
    );
  }
}
