// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'GitHub Boost';

  @override
  String get appTagline => '国内镜像加速下载';

  @override
  String get tabDownloads => '下载';

  @override
  String get tabBrowser => '浏览';

  @override
  String get tabSettings => '设置';

  @override
  String get mirrorStatus => '加速镜像';

  @override
  String get mirrorBest => '当前最佳';

  @override
  String get mirrorProbing => '探测中…';

  @override
  String get mirrorRefresh => '重新探测镜像';

  @override
  String get mirrorNone => '暂无可用镜像';

  @override
  String mirrorCount(int available, int total) {
    return '$available/$total 可用';
  }

  @override
  String lastProbed(String time) {
    return '上次探测 $time';
  }

  @override
  String get mirrorDirect => '直连';

  @override
  String get urlInputHint =>
      '粘贴 GitHub 链接，例如 https://github.com/owner/repo/releases/download/v1.0.0/app.apk';

  @override
  String get startDownload => '开始下载';

  @override
  String get downloadShort => '下载';

  @override
  String get invalidLink => '不是有效的 GitHub 链接';

  @override
  String get useMirror => '使用加速镜像';

  @override
  String get downloadStarted => '已加入下载队列';

  @override
  String get sectionActive => '进行中';

  @override
  String get sectionCompleted => '已完成';

  @override
  String taskSummary(int count) {
    return '共 $count 个下载任务 · 下拉可重新探测镜像';
  }

  @override
  String get emptyTitle => '还没有下载任务';

  @override
  String get emptySubtitle => '粘贴 GitHub 发布包、raw 文件或仓库压缩包链接，自动挑选最快的国内镜像。';

  @override
  String get emptyHint => '也可以从其他应用把 GitHub 链接分享到本应用。';

  @override
  String get browseNow => '在应用内打开';

  @override
  String get statusQueued => '排队中';

  @override
  String get statusProbing => '探测中';

  @override
  String get statusDownloading => '下载中';

  @override
  String get statusPaused => '已暂停';

  @override
  String get statusMerging => '合并中';

  @override
  String get statusCompleted => '已完成';

  @override
  String get statusFailed => '失败';

  @override
  String get statusCanceled => '已取消';

  @override
  String get actionPause => '暂停';

  @override
  String get actionResume => '继续';

  @override
  String get actionCancel => '取消';

  @override
  String get actionRetry => '重试';

  @override
  String get actionOpen => '打开';

  @override
  String get actionShare => '分享';

  @override
  String get actionDelete => '删除';

  @override
  String get actionCheckUpdate => '检查更新';

  @override
  String get actionInstall => '安装';

  @override
  String get actionRedownload => '重新下载';

  @override
  String get speed => '速度';

  @override
  String get eta => '剩余';

  @override
  String get size => '大小';

  @override
  String get downloaded => '已下载';

  @override
  String get threads => '线程';

  @override
  String get segments => '分段';

  @override
  String get retryCount => '重试次数';

  @override
  String get timeoutSeconds => '超时';

  @override
  String get detailTitle => '任务详情';

  @override
  String get detailSource => '来源';

  @override
  String get detailRepo => '仓库';

  @override
  String get detailTag => '版本';

  @override
  String get detailMirror => '下载镜像';

  @override
  String get detailParams => '本次参数';

  @override
  String get detailOriginalUrl => '原始链接';

  @override
  String get detailSegments => '分段进度';

  @override
  String segmentIndex(int index) {
    return '分段 $index';
  }

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsStyle => '界面风格';

  @override
  String get styleMaterial => 'Material Expressive';

  @override
  String get styleMiuix => 'Miuix';

  @override
  String get settingsPalette => '主题配色';

  @override
  String get settingsPaletteSystem => '跟随系统取色';

  @override
  String get settingsThemeMode => '深浅色';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get settingsLanguage => '语言';

  @override
  String get langSystem => '跟随系统';

  @override
  String get langZhHans => '简体中文';

  @override
  String get langZhHant => '繁體中文';

  @override
  String get langEn => 'English';

  @override
  String get settingsDownload => '下载';

  @override
  String get settingsSaveDir => '保存目录';

  @override
  String get settingsSegments => '多线程分段数';

  @override
  String get settingsSegmentsHint => '同时下载的分段数量，1 表示单线程。';

  @override
  String get settingsRetries => '下载重试次数';

  @override
  String get settingsSpeedLimit => '限速';

  @override
  String get settingsConcurrency => '同时下载任务数';

  @override
  String get settingsNetwork => '网络与探测';

  @override
  String get settingsProbeConcurrency => '探测并发数';

  @override
  String get settingsProbeConcurrencyHint => '同时探测的镜像数量。';

  @override
  String get settingsTimeout => '请求超时';

  @override
  String get settingsTimeoutHint => '单位秒，用于探测与下载连接。';

  @override
  String secondsValue(int value) {
    return '$value 秒';
  }

  @override
  String get settingsProxy => '本地代理';

  @override
  String get settingsProxyNone => '不使用';

  @override
  String get settingsProxyHttp => 'HTTP';

  @override
  String get settingsProxyHttps => 'HTTPS';

  @override
  String get settingsProxySocks5 => 'SOCKS5';

  @override
  String get settingsProxyHost => '地址';

  @override
  String get settingsProxyPort => '端口';

  @override
  String get settingsProxyUser => '用户名（可选）';

  @override
  String get settingsProxyPassword => '密码（可选）';

  @override
  String get settingsTestConnection => '测试连通性';

  @override
  String get testing => '测试中…';

  @override
  String testSuccess(int ms) {
    return '连接成功，耗时 $ms ms';
  }

  @override
  String testFailed(String message) {
    return '连接失败：$message';
  }

  @override
  String get settingsMirrors => '加速镜像管理';

  @override
  String settingsMirrorsHint(int count) {
    return '已启用 $count 个';
  }

  @override
  String get settingsAbout => '关于';

  @override
  String get settingsVersion => '版本';

  @override
  String get settingsLogs => '诊断日志';

  @override
  String get settingsClearLogs => '清空日志';

  @override
  String get settingsToken => 'GitHub Token';

  @override
  String get tokenHint => '用于检查更新，避免 API 限流';

  @override
  String get unlimited => '不限速';

  @override
  String get paletteIndigo => '靛紫';

  @override
  String get paletteOcean => '海蓝';

  @override
  String get paletteMint => '薄荷';

  @override
  String get paletteSunset => '落日';

  @override
  String get paletteRose => '玫瑰';

  @override
  String get paletteForest => '森野';

  @override
  String get mirrorsTitle => '加速镜像';

  @override
  String get mirrorAdd => '添加镜像';

  @override
  String get mirrorEdit => '编辑镜像';

  @override
  String get mirrorName => '名称';

  @override
  String get mirrorPrefix => '加速前缀（以 / 结尾）';

  @override
  String get mirrorDelete => '删除镜像';

  @override
  String mirrorDeleteConfirm(String name) {
    return '确定删除镜像 $name？';
  }

  @override
  String get mirrorLatency => '延迟';

  @override
  String get mirrorBuiltin => '内置';

  @override
  String get mirrorUnavailable => '不可用';

  @override
  String get mirrorEnabled => '启用';

  @override
  String get save => '保存';

  @override
  String get cancel => '取消';

  @override
  String get confirm => '确定';

  @override
  String get delete => '删除';

  @override
  String get nameRequired => '请填写名称';

  @override
  String get prefixInvalid => '前缀需以 http(s):// 开头';

  @override
  String get proxyTitle => '代理设置';

  @override
  String get proxyHint => '支持 HTTP(S) 与 SOCKS5，下载与探测都会使用该代理。';

  @override
  String get proxySaved => '代理已保存';

  @override
  String get browserTitle => '浏览器';

  @override
  String get browserHint => '输入 GitHub 链接';

  @override
  String get browserMirrorMode => '镜像模式';

  @override
  String get browserBoostMode => '加速模式';

  @override
  String get browserOriginalMode => '原站';

  @override
  String get browserDownloadBanner => '检测到 GitHub 资源链接';

  @override
  String get browserDownloadNow => '用镜像下载';

  @override
  String get browserOpenExternal => '用系统浏览器打开';

  @override
  String get browserWebUnsupported => '当前平台不支持内置浏览器，将使用系统浏览器打开。';

  @override
  String get updateChecking => '检查更新中…';

  @override
  String updateAvailable(String tag) {
    return '发现新版本 $tag';
  }

  @override
  String get updateLatest => '已是最新版本';

  @override
  String get updateFailed => '检查更新失败';

  @override
  String get updateUnsupported => '该来源不支持检查更新';

  @override
  String get assetMissing => '新版本中没有同名文件';

  @override
  String get notifChannelName => '下载通知';

  @override
  String notifDownloading(String name) {
    return '正在下载 $name';
  }

  @override
  String get notifCompleted => '下载完成';

  @override
  String get notifFailed => '下载失败';

  @override
  String get deleteTaskPrompt => '只删除下载记录，或连同已下载的文件一并删除？';

  @override
  String get deleteTaskOnly => '仅删除任务';

  @override
  String get deleteTaskOnlyHint => '已下载的文件保留在原位置';

  @override
  String get deleteTaskAndFile => '连同文件删除';

  @override
  String get deleteTaskAndFileHint => '同时删除磁盘上的已下载文件';

  @override
  String get fileDeleteFailed => '文件删除失败';

  @override
  String get installPermissionNeeded => '请先允许安装未知应用，授权后再次点击安装';

  @override
  String get installFailed => '无法启动安装程序';

  @override
  String get errorGeneric => '操作失败';

  @override
  String get copied => '已复制';

  @override
  String get logsEmpty => '暂无日志';

  @override
  String get taskNotFound => '任务不存在';

  @override
  String get settingsAppearanceDesc => '界面风格、主题配色与深浅色';

  @override
  String get settingsDownloadDesc => '线程、重试、限速与保存目录';

  @override
  String get settingsNetworkDesc => '镜像探测、超时、代理与镜像管理';

  @override
  String get settingsAboutDesc => '版本、鸣谢、版权与日志';

  @override
  String get settingsCredits => '鸣谢';

  @override
  String get settingsCreditsBody =>
      '本项目基于 Flutter 与 Riverpod 构建，并使用了 flutter_miuix、flutter_inappwebview、dynamic_color、intl、url_launcher、share_plus、open_filex、path_provider、shared_preferences、flutter_secure_storage 与 crypto 等开源项目，感谢它们的维护者；同时感谢 Cloudflare、Google 与阿里云提供的公共 DoH 服务，以及为开源社区提供加速的公共镜像服务。';

  @override
  String get externalDownloadTitle => '该链接不支持内置下载';

  @override
  String get externalDownloadBody =>
      '内置下载仅支持 GitHub 相关域名（github.com、raw.githubusercontent.com 等）。是否改用系统浏览器打开？';

  @override
  String get externalDownloadOpen => '用浏览器打开';

  @override
  String get settingsCopyright => '版权声明';

  @override
  String get settingsCopyrightBody =>
      '© 2026 GitHub Boost 保留所有权利。本应用仅对公开可访问的 GitHub 资源进行加速，请遵守各仓库的许可协议。';

  @override
  String get settingsSaveDirDefault => '下载/GithubBoostDownloader';

  @override
  String get settingsSaveDirHint => '文件默认保存到系统下载目录。';

  @override
  String get settingsPickFolder => '更改文件夹';

  @override
  String get settingsFolderPicked => '下载目录已更新';

  @override
  String get settingsFolderPickFailed => '无法使用该文件夹';

  @override
  String get settingsResetFolder => '恢复系统默认';

  @override
  String get browserSearchTitle => '搜索 GitHub';

  @override
  String get browserSearchHint => '搜索仓库、代码或议题';

  @override
  String get browserSearchType => '搜索范围';

  @override
  String get searchTypeCode => '代码';

  @override
  String get searchTypeRepositories => '仓库';

  @override
  String get searchTypeIssues => '议题';

  @override
  String get browserSearchButton => '搜索';

  @override
  String get browserBackToSearch => '返回搜索';

  @override
  String get downloadOptionsTitle => '下载选项';

  @override
  String get downloadOptionsFileName => '文件名';

  @override
  String get downloadOptionsThreads => '线程数';

  @override
  String get downloadOptionsSegments => '分段数';

  @override
  String get downloadOptionsThreadsHint => '同一时间使用的并行连接数，同时也是分段数。';

  @override
  String get downloadOptionsSegmentsHint => '文件切分成的分段数量。';

  @override
  String get downloadOptionsSaveTo => '保存到';

  @override
  String get downloadOptionsStart => '开始下载';

  @override
  String get downloadOptionsChangeFolder => '更改';

  @override
  String get downloadOptionsInvalidName => '文件名不能为空';

  @override
  String get downloadOptionsLink => '下载链接';

  @override
  String get copyLink => '复制链接';

  @override
  String get actionUpdate => '更新';

  @override
  String get actionArchive => '归档';

  @override
  String get actionUnarchive => '取消归档';

  @override
  String get selectAll => '全选';

  @override
  String get clearSelection => '取消选择';

  @override
  String selectedCount(int count) {
    return '已选择 $count 项';
  }

  @override
  String get sectionArchived => '已归档';

  @override
  String batchTasks(int count) {
    return '$count 个任务';
  }

  @override
  String archiveDone(int count) {
    return '已归档 $count 个任务';
  }

  @override
  String get updateDialogTitle => '发现新版本';

  @override
  String updateDialogBody(String current, String latest) {
    return '当前 $current，最新 $latest。是否立即下载最新版本？';
  }

  @override
  String get updateDeleteOld => '删除旧版本文件';

  @override
  String get updateDeleteOldHint => '新版本下载完成后自动删除旧文件';

  @override
  String get browserTabs => '标签页';

  @override
  String get browserNewTab => '新建标签页';

  @override
  String get browserCloseTab => '关闭标签页';

  @override
  String get browserErrorTitle => '无法连接到该页面';

  @override
  String get browserErrorHint => '请检查网络，或试试镜像模式。';

  @override
  String get browserRetry => '重试';

  @override
  String get browserPullRefreshHint => '下拉可刷新页面';

  @override
  String get downloadOptionsThreadsEqualsSegments => '线程数即分段数，可在「设置 → 下载」中调整。';

  @override
  String get settingsBrowser => '浏览器';

  @override
  String get settingsKeepBrowserSession => '退出后保留浏览页面';

  @override
  String get settingsKeepBrowserSessionDesc => '重新打开应用时恢复上次访问的页面与标签页。';

  @override
  String get settingsDnsOptimize => 'DNS 优选';

  @override
  String get settingsDnsOptimizeDesc => '为内置浏览器挑选最快可用的 GitHub IP';

  @override
  String get settingsDnsEnable => '启用智能 IP 加速';

  @override
  String get settingsDnsEnableDesc => '通过本机代理让内置浏览器使用 DoH 优选出的 GitHub IP。';

  @override
  String get settingsDnsProvider => 'DNS 服务';

  @override
  String get settingsDnsProviderCloudflare => 'Cloudflare';

  @override
  String get settingsDnsProviderGoogle => 'Google';

  @override
  String get settingsDnsProviderAliyun => '阿里云 DNS';

  @override
  String get settingsDnsProviderCustom => '自定义 DoH';

  @override
  String get settingsDnsCustomUrl => '自定义 DoH 地址';

  @override
  String get settingsDnsCustomUrlHint =>
      '例如 https://dns.example.com/resolve，查询参数会自动附加 name 与 type。';

  @override
  String get settingsDnsSaved => '已保存';

  @override
  String get settingsDnsResult => '探测结果';

  @override
  String get settingsDnsProxyStatus => '代理状态';

  @override
  String settingsDnsProxyRunning(int port) {
    return '运行中 · 127.0.0.1:$port';
  }

  @override
  String get settingsDnsProxyOff => '未启用';

  @override
  String get settingsDnsLastProbe => '上次探测';

  @override
  String get settingsDnsNever => '尚未探测';

  @override
  String get settingsDnsProbe => '立即探测';

  @override
  String get settingsDnsProbing => '探测中…';

  @override
  String get settingsDnsDisabledHint => '开启后会在后台探测并应用最优 IP。';

  @override
  String get settingsDnsUnsupported => '当前平台或 WebView 版本不支持本机代理加速。';

  @override
  String get settingsDnsHosts => '优化主机';

  @override
  String settingsDnsCandidates(int count) {
    return '$count 个候选';
  }

  @override
  String get settingsDnsNoIp => '未探测到可用 IP';

  @override
  String get settingsDnsEnabled => '已启用';

  @override
  String get settingsDnsDisabled => '未启用';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get appTitle => 'GitHub Boost';

  @override
  String get appTagline => '國內鏡像加速下載';

  @override
  String get tabDownloads => '下載';

  @override
  String get tabBrowser => '瀏覽';

  @override
  String get tabSettings => '設定';

  @override
  String get mirrorStatus => '加速鏡像';

  @override
  String get mirrorBest => '目前最佳';

  @override
  String get mirrorProbing => '偵測中…';

  @override
  String get mirrorRefresh => '重新偵測鏡像';

  @override
  String get mirrorNone => '暫無可用鏡像';

  @override
  String mirrorCount(int available, int total) {
    return '$available/$total 可用';
  }

  @override
  String lastProbed(String time) {
    return '上次偵測 $time';
  }

  @override
  String get mirrorDirect => '直連';

  @override
  String get urlInputHint =>
      '貼上 GitHub 連結，例如 https://github.com/owner/repo/releases/download/v1.0.0/app.apk';

  @override
  String get startDownload => '開始下載';

  @override
  String get downloadShort => '下載';

  @override
  String get invalidLink => '不是有效的 GitHub 連結';

  @override
  String get useMirror => '使用加速鏡像';

  @override
  String get downloadStarted => '已加入下載佇列';

  @override
  String get sectionActive => '進行中';

  @override
  String get sectionCompleted => '已完成';

  @override
  String taskSummary(int count) {
    return '共 $count 個下載任務 · 下拉可重新偵測鏡像';
  }

  @override
  String get emptyTitle => '還沒有下載任務';

  @override
  String get emptySubtitle => '貼上 GitHub 發佈包、raw 檔案或倉庫壓縮包連結，自動挑選最快的國內鏡像。';

  @override
  String get emptyHint => '也可以從其他應用把 GitHub 連結分享到本應用。';

  @override
  String get browseNow => '在應用內開啟';

  @override
  String get statusQueued => '排隊中';

  @override
  String get statusProbing => '偵測中';

  @override
  String get statusDownloading => '下載中';

  @override
  String get statusPaused => '已暫停';

  @override
  String get statusMerging => '合併中';

  @override
  String get statusCompleted => '已完成';

  @override
  String get statusFailed => '失敗';

  @override
  String get statusCanceled => '已取消';

  @override
  String get actionPause => '暫停';

  @override
  String get actionResume => '繼續';

  @override
  String get actionCancel => '取消';

  @override
  String get actionRetry => '重試';

  @override
  String get actionOpen => '開啟';

  @override
  String get actionShare => '分享';

  @override
  String get actionDelete => '刪除';

  @override
  String get actionCheckUpdate => '檢查更新';

  @override
  String get actionInstall => '安裝';

  @override
  String get actionRedownload => '重新下載';

  @override
  String get speed => '速度';

  @override
  String get eta => '剩餘';

  @override
  String get size => '大小';

  @override
  String get downloaded => '已下載';

  @override
  String get threads => '執行緒';

  @override
  String get segments => '分段';

  @override
  String get retryCount => '重試次數';

  @override
  String get timeoutSeconds => '逾時';

  @override
  String get detailTitle => '任務詳情';

  @override
  String get detailSource => '來源';

  @override
  String get detailRepo => '倉庫';

  @override
  String get detailTag => '版本';

  @override
  String get detailMirror => '下載鏡像';

  @override
  String get detailParams => '本次參數';

  @override
  String get detailOriginalUrl => '原始連結';

  @override
  String get detailSegments => '分段進度';

  @override
  String segmentIndex(int index) {
    return '分段 $index';
  }

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsAppearance => '外觀';

  @override
  String get settingsStyle => '介面風格';

  @override
  String get styleMaterial => 'Material Expressive';

  @override
  String get styleMiuix => 'Miuix';

  @override
  String get settingsPalette => '主題配色';

  @override
  String get settingsPaletteSystem => '跟隨系統取色';

  @override
  String get settingsThemeMode => '深淺色';

  @override
  String get themeSystem => '跟隨系統';

  @override
  String get themeLight => '淺色';

  @override
  String get themeDark => '深色';

  @override
  String get settingsLanguage => '語言';

  @override
  String get langSystem => '跟隨系統';

  @override
  String get langZhHans => '简体中文';

  @override
  String get langZhHant => '繁體中文';

  @override
  String get langEn => 'English';

  @override
  String get settingsDownload => '下載';

  @override
  String get settingsSaveDir => '儲存目錄';

  @override
  String get settingsSegments => '多執行緒分段數';

  @override
  String get settingsSegmentsHint => '同時下載的分段數量，1 表示單執行緒。';

  @override
  String get settingsRetries => '下載重試次數';

  @override
  String get settingsSpeedLimit => '限速';

  @override
  String get settingsConcurrency => '同時下載任務數';

  @override
  String get settingsNetwork => '網路與偵測';

  @override
  String get settingsProbeConcurrency => '偵測併發數';

  @override
  String get settingsProbeConcurrencyHint => '同時偵測的鏡像數量。';

  @override
  String get settingsTimeout => '請求逾時';

  @override
  String get settingsTimeoutHint => '單位秒，用於偵測與下載連線。';

  @override
  String secondsValue(int value) {
    return '$value 秒';
  }

  @override
  String get settingsProxy => '本機代理';

  @override
  String get settingsProxyNone => '不使用';

  @override
  String get settingsProxyHttp => 'HTTP';

  @override
  String get settingsProxyHttps => 'HTTPS';

  @override
  String get settingsProxySocks5 => 'SOCKS5';

  @override
  String get settingsProxyHost => '位址';

  @override
  String get settingsProxyPort => '連接埠';

  @override
  String get settingsProxyUser => '使用者名稱（選填）';

  @override
  String get settingsProxyPassword => '密碼（選填）';

  @override
  String get settingsTestConnection => '測試連線';

  @override
  String get testing => '測試中…';

  @override
  String testSuccess(int ms) {
    return '連線成功，耗時 $ms ms';
  }

  @override
  String testFailed(String message) {
    return '連線失敗：$message';
  }

  @override
  String get settingsMirrors => '加速鏡像管理';

  @override
  String settingsMirrorsHint(int count) {
    return '已啟用 $count 個';
  }

  @override
  String get settingsAbout => '關於';

  @override
  String get settingsVersion => '版本';

  @override
  String get settingsLogs => '診斷日誌';

  @override
  String get settingsClearLogs => '清除日誌';

  @override
  String get settingsToken => 'GitHub Token';

  @override
  String get tokenHint => '用於檢查更新，避免 API 限流';

  @override
  String get unlimited => '不限速';

  @override
  String get paletteIndigo => '靛紫';

  @override
  String get paletteOcean => '海藍';

  @override
  String get paletteMint => '薄荷';

  @override
  String get paletteSunset => '落日';

  @override
  String get paletteRose => '玫瑰';

  @override
  String get paletteForest => '森野';

  @override
  String get mirrorsTitle => '加速鏡像';

  @override
  String get mirrorAdd => '新增鏡像';

  @override
  String get mirrorEdit => '編輯鏡像';

  @override
  String get mirrorName => '名稱';

  @override
  String get mirrorPrefix => '加速前綴（以 / 結尾）';

  @override
  String get mirrorDelete => '刪除鏡像';

  @override
  String mirrorDeleteConfirm(String name) {
    return '確定刪除鏡像 $name？';
  }

  @override
  String get mirrorLatency => '延遲';

  @override
  String get mirrorBuiltin => '內建';

  @override
  String get mirrorUnavailable => '不可用';

  @override
  String get mirrorEnabled => '啟用';

  @override
  String get save => '儲存';

  @override
  String get cancel => '取消';

  @override
  String get confirm => '確定';

  @override
  String get delete => '刪除';

  @override
  String get nameRequired => '請填寫名稱';

  @override
  String get prefixInvalid => '前綴需以 http(s):// 開頭';

  @override
  String get proxyTitle => '代理設定';

  @override
  String get proxyHint => '支援 HTTP(S) 與 SOCKS5，下載與偵測都會使用該代理。';

  @override
  String get proxySaved => '代理已儲存';

  @override
  String get browserTitle => '瀏覽器';

  @override
  String get browserHint => '輸入 GitHub 連結';

  @override
  String get browserMirrorMode => '鏡像模式';

  @override
  String get browserBoostMode => '加速模式';

  @override
  String get browserOriginalMode => '原站';

  @override
  String get browserDownloadBanner => '偵測到 GitHub 資源連結';

  @override
  String get browserDownloadNow => '用鏡像下載';

  @override
  String get browserOpenExternal => '用系統瀏覽器開啟';

  @override
  String get browserWebUnsupported => '目前平台不支援內建瀏覽器，將使用系統瀏覽器開啟。';

  @override
  String get updateChecking => '檢查更新中…';

  @override
  String updateAvailable(String tag) {
    return '發現新版本 $tag';
  }

  @override
  String get updateLatest => '已是最新版本';

  @override
  String get updateFailed => '檢查更新失敗';

  @override
  String get updateUnsupported => '該來源不支援檢查更新';

  @override
  String get assetMissing => '新版本中沒有同名檔案';

  @override
  String get notifChannelName => '下載通知';

  @override
  String notifDownloading(String name) {
    return '正在下載 $name';
  }

  @override
  String get notifCompleted => '下載完成';

  @override
  String get notifFailed => '下載失敗';

  @override
  String get deleteTaskPrompt => '只刪除下載記錄，或連同已下載的檔案一併刪除？';

  @override
  String get deleteTaskOnly => '僅刪除任務';

  @override
  String get deleteTaskOnlyHint => '已下載的檔案保留在原位置';

  @override
  String get deleteTaskAndFile => '連同檔案刪除';

  @override
  String get deleteTaskAndFileHint => '同時刪除磁碟上的已下載檔案';

  @override
  String get fileDeleteFailed => '檔案刪除失敗';

  @override
  String get installPermissionNeeded => '請先允許安裝未知應用程式，授權後再次點擊安裝';

  @override
  String get installFailed => '無法啟動安裝程式';

  @override
  String get errorGeneric => '操作失敗';

  @override
  String get copied => '已複製';

  @override
  String get logsEmpty => '暫無日誌';

  @override
  String get taskNotFound => '任務不存在';

  @override
  String get settingsAppearanceDesc => '介面風格、主題配色與深淺色';

  @override
  String get settingsDownloadDesc => '執行緒、重試、限速與儲存目錄';

  @override
  String get settingsNetworkDesc => '鏡像偵測、逾時、代理與鏡像管理';

  @override
  String get settingsAboutDesc => '版本、鳴謝、版權與日誌';

  @override
  String get settingsCredits => '鳴謝';

  @override
  String get settingsCreditsBody =>
      '本專案以 Flutter 與 Riverpod 建置，並使用 flutter_miuix、flutter_inappwebview、dynamic_color、intl、url_launcher、share_plus、open_filex、path_provider、shared_preferences、flutter_secure_storage 與 crypto 等開源專案，感謝其維護者；同時感謝 Cloudflare、Google 與阿里雲提供的公共 DoH 服務，以及為開源社群提供加速的公共鏡像服務。';

  @override
  String get externalDownloadTitle => '此連結不支援內建下載';

  @override
  String get externalDownloadBody =>
      '內建下載僅支援 GitHub 相關網域（github.com、raw.githubusercontent.com 等）。是否改用系統瀏覽器開啟？';

  @override
  String get externalDownloadOpen => '以瀏覽器開啟';

  @override
  String get settingsCopyright => '版權聲明';

  @override
  String get settingsCopyrightBody =>
      '© 2026 GitHub Boost 保留所有權利。本應用僅對公開可存取的 GitHub 資源進行加速，請遵守各儲存庫的授權條款。';

  @override
  String get settingsSaveDirDefault => '下載/GithubBoostDownloader';

  @override
  String get settingsSaveDirHint => '檔案預設儲存到系統下載目錄。';

  @override
  String get settingsPickFolder => '變更資料夾';

  @override
  String get settingsFolderPicked => '下載目錄已更新';

  @override
  String get settingsFolderPickFailed => '無法使用該資料夾';

  @override
  String get settingsResetFolder => '恢復系統預設';

  @override
  String get browserSearchTitle => '搜尋 GitHub';

  @override
  String get browserSearchHint => '搜尋儲存庫、程式碼或議題';

  @override
  String get browserSearchType => '搜尋範圍';

  @override
  String get searchTypeCode => '程式碼';

  @override
  String get searchTypeRepositories => '儲存庫';

  @override
  String get searchTypeIssues => '議題';

  @override
  String get browserSearchButton => '搜尋';

  @override
  String get browserBackToSearch => '返回搜尋';

  @override
  String get downloadOptionsTitle => '下載選項';

  @override
  String get downloadOptionsFileName => '檔案名稱';

  @override
  String get downloadOptionsThreads => '執行緒數';

  @override
  String get downloadOptionsSegments => '分段數';

  @override
  String get downloadOptionsThreadsHint => '同時使用的平行連線數，同時也是分段數。';

  @override
  String get downloadOptionsSegmentsHint => '檔案切分成的分段數量。';

  @override
  String get downloadOptionsSaveTo => '儲存到';

  @override
  String get downloadOptionsStart => '開始下載';

  @override
  String get downloadOptionsChangeFolder => '變更';

  @override
  String get downloadOptionsInvalidName => '檔名不能為空';

  @override
  String get downloadOptionsLink => '下載連結';

  @override
  String get copyLink => '複製連結';

  @override
  String get actionUpdate => '更新';

  @override
  String get actionArchive => '歸檔';

  @override
  String get actionUnarchive => '取消歸檔';

  @override
  String get selectAll => '全選';

  @override
  String get clearSelection => '取消選取';

  @override
  String selectedCount(int count) {
    return '已選取 $count 項';
  }

  @override
  String get sectionArchived => '已歸檔';

  @override
  String batchTasks(int count) {
    return '$count 個任務';
  }

  @override
  String archiveDone(int count) {
    return '已歸檔 $count 個任務';
  }

  @override
  String get updateDialogTitle => '發現新版本';

  @override
  String updateDialogBody(String current, String latest) {
    return '目前 $current，最新 $latest。是否立即下載最新版本？';
  }

  @override
  String get updateDeleteOld => '刪除舊版本檔案';

  @override
  String get updateDeleteOldHint => '新版本下載完成後自動刪除舊檔案';

  @override
  String get browserTabs => '分頁';

  @override
  String get browserNewTab => '新增分頁';

  @override
  String get browserCloseTab => '關閉分頁';

  @override
  String get browserErrorTitle => '無法連線到此頁面';

  @override
  String get browserErrorHint => '請檢查網路，或改用鏡像模式。';

  @override
  String get browserRetry => '重試';

  @override
  String get browserPullRefreshHint => '下拉可重新整理頁面';

  @override
  String get downloadOptionsThreadsEqualsSegments => '執行緒數即分段數，可在「設定 → 下載」中調整。';

  @override
  String get settingsBrowser => '瀏覽器';

  @override
  String get settingsKeepBrowserSession => '結束後保留瀏覽頁面';

  @override
  String get settingsKeepBrowserSessionDesc => '重新開啟應用程式時還原上次瀏覽的頁面與分頁。';

  @override
  String get settingsDnsOptimize => 'DNS 優選';

  @override
  String get settingsDnsOptimizeDesc => '為內建瀏覽器挑選最快可用的 GitHub IP';

  @override
  String get settingsDnsEnable => '啟用智慧 IP 加速';

  @override
  String get settingsDnsEnableDesc => '透過本機代理讓內建瀏覽器使用 DoH 優選出的 GitHub IP。';

  @override
  String get settingsDnsProvider => 'DNS 服務';

  @override
  String get settingsDnsProviderCloudflare => 'Cloudflare';

  @override
  String get settingsDnsProviderGoogle => 'Google';

  @override
  String get settingsDnsProviderAliyun => '阿里雲 DNS';

  @override
  String get settingsDnsProviderCustom => '自訂 DoH';

  @override
  String get settingsDnsCustomUrl => '自訂 DoH 位址';

  @override
  String get settingsDnsCustomUrlHint =>
      '例如 https://dns.example.com/resolve，查詢參數會自動附加 name 與 type。';

  @override
  String get settingsDnsSaved => '已儲存';

  @override
  String get settingsDnsResult => '探測結果';

  @override
  String get settingsDnsProxyStatus => '代理狀態';

  @override
  String settingsDnsProxyRunning(int port) {
    return '執行中 · 127.0.0.1:$port';
  }

  @override
  String get settingsDnsProxyOff => '未啟用';

  @override
  String get settingsDnsLastProbe => '上次探測';

  @override
  String get settingsDnsNever => '尚未探測';

  @override
  String get settingsDnsProbe => '立即探測';

  @override
  String get settingsDnsProbing => '探測中…';

  @override
  String get settingsDnsDisabledHint => '開啟後會在背景探測並套用最優 IP。';

  @override
  String get settingsDnsUnsupported => '目前平台或 WebView 版本不支援本機代理加速。';

  @override
  String get settingsDnsHosts => '優化主機';

  @override
  String settingsDnsCandidates(int count) {
    return '$count 個候選';
  }

  @override
  String get settingsDnsNoIp => '未探測到可用 IP';

  @override
  String get settingsDnsEnabled => '已啟用';

  @override
  String get settingsDnsDisabled => '未啟用';
}
