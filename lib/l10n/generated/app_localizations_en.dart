// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'GitHub Boost';

  @override
  String get appTagline => 'Accelerated downloads via China mirrors';

  @override
  String get tabDownloads => 'Downloads';

  @override
  String get tabBrowser => 'Browse';

  @override
  String get tabSettings => 'Settings';

  @override
  String get mirrorStatus => 'Acceleration mirror';

  @override
  String get mirrorBest => 'Best available';

  @override
  String get mirrorProbing => 'Probing…';

  @override
  String get mirrorRefresh => 'Re-probe mirrors';

  @override
  String get mirrorNone => 'No available mirror';

  @override
  String mirrorCount(int available, int total) {
    return '$available/$total online';
  }

  @override
  String lastProbed(String time) {
    return 'Probed $time';
  }

  @override
  String get mirrorDirect => 'Direct';

  @override
  String get urlInputHint =>
      'Paste a GitHub link, e.g. https://github.com/owner/repo/releases/download/v1.0.0/app.apk';

  @override
  String get startDownload => 'Download';

  @override
  String get downloadShort => 'Download';

  @override
  String get invalidLink => 'Not a valid GitHub link';

  @override
  String get useMirror => 'Use acceleration mirror';

  @override
  String get downloadStarted => 'Added to download queue';

  @override
  String get sectionActive => 'In progress';

  @override
  String get sectionCompleted => 'Completed';

  @override
  String taskSummary(int count) {
    return '$count downloads · pull down to re-probe mirrors';
  }

  @override
  String get emptyTitle => 'No downloads yet';

  @override
  String get emptySubtitle =>
      'Paste a GitHub release asset, raw file or archive link — the app picks the fastest China mirror automatically.';

  @override
  String get emptyHint =>
      'You can also share a GitHub link from another app to this one.';

  @override
  String get browseNow => 'Open in-app browser';

  @override
  String get statusQueued => 'Queued';

  @override
  String get statusProbing => 'Probing';

  @override
  String get statusDownloading => 'Downloading';

  @override
  String get statusPaused => 'Paused';

  @override
  String get statusMerging => 'Merging';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get statusFailed => 'Failed';

  @override
  String get statusCanceled => 'Canceled';

  @override
  String get actionPause => 'Pause';

  @override
  String get actionResume => 'Resume';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionOpen => 'Open';

  @override
  String get actionShare => 'Share';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionCheckUpdate => 'Check update';

  @override
  String get actionInstall => 'Install';

  @override
  String get actionRedownload => 'Download again';

  @override
  String get speed => 'Speed';

  @override
  String get eta => 'ETA';

  @override
  String get size => 'Size';

  @override
  String get downloaded => 'Downloaded';

  @override
  String get threads => 'Threads';

  @override
  String get segments => 'Segments';

  @override
  String get retryCount => 'Retries';

  @override
  String get timeoutSeconds => 'Timeout';

  @override
  String get detailTitle => 'Task details';

  @override
  String get detailSource => 'Source';

  @override
  String get detailRepo => 'Repository';

  @override
  String get detailTag => 'Version';

  @override
  String get detailMirror => 'Mirror';

  @override
  String get detailParams => 'Parameters used';

  @override
  String get detailOriginalUrl => 'Original URL';

  @override
  String get detailSegments => 'Segment progress';

  @override
  String segmentIndex(int index) {
    return 'Segment $index';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsStyle => 'UI style';

  @override
  String get styleMaterial => 'Material Expressive';

  @override
  String get styleMiuix => 'Miuix';

  @override
  String get settingsPalette => 'Color palette';

  @override
  String get settingsPaletteSystem => 'System dynamic color';

  @override
  String get settingsThemeMode => 'Brightness';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get langSystem => 'System';

  @override
  String get langZhHans => '简体中文';

  @override
  String get langZhHant => '繁體中文';

  @override
  String get langEn => 'English';

  @override
  String get settingsDownload => 'Downloads';

  @override
  String get settingsSaveDir => 'Save folder';

  @override
  String get settingsSegments => 'Parallel segments';

  @override
  String get settingsSegmentsHint =>
      'Number of segments downloaded at the same time. 1 means single thread.';

  @override
  String get settingsRetries => 'Download retries';

  @override
  String get settingsSpeedLimit => 'Speed limit';

  @override
  String get settingsConcurrency => 'Concurrent tasks';

  @override
  String get settingsNetwork => 'Network & probing';

  @override
  String get settingsProbeConcurrency => 'Probe concurrency';

  @override
  String get settingsProbeConcurrencyHint =>
      'How many mirrors are probed simultaneously.';

  @override
  String get settingsTimeout => 'Request timeout';

  @override
  String get settingsTimeoutHint =>
      'Seconds, used for probing and download connections.';

  @override
  String secondsValue(int value) {
    return '${value}s';
  }

  @override
  String get settingsProxy => 'Local proxy';

  @override
  String get settingsProxyNone => 'None';

  @override
  String get settingsProxyHttp => 'HTTP';

  @override
  String get settingsProxyHttps => 'HTTPS';

  @override
  String get settingsProxySocks5 => 'SOCKS5';

  @override
  String get settingsProxyHost => 'Host';

  @override
  String get settingsProxyPort => 'Port';

  @override
  String get settingsProxyUser => 'Username (optional)';

  @override
  String get settingsProxyPassword => 'Password (optional)';

  @override
  String get settingsTestConnection => 'Test connection';

  @override
  String get testing => 'Testing…';

  @override
  String testSuccess(int ms) {
    return 'Connected in $ms ms';
  }

  @override
  String testFailed(String message) {
    return 'Connection failed: $message';
  }

  @override
  String get settingsMirrors => 'Acceleration mirrors';

  @override
  String settingsMirrorsHint(int count) {
    return '$count enabled';
  }

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsLogs => 'Diagnostic logs';

  @override
  String get settingsClearLogs => 'Clear logs';

  @override
  String get settingsToken => 'GitHub token';

  @override
  String get tokenHint => 'Used for update checks to avoid API rate limits';

  @override
  String get unlimited => 'Unlimited';

  @override
  String get paletteIndigo => 'Indigo';

  @override
  String get paletteOcean => 'Ocean';

  @override
  String get paletteMint => 'Mint';

  @override
  String get paletteSunset => 'Sunset';

  @override
  String get paletteRose => 'Rose';

  @override
  String get paletteForest => 'Forest';

  @override
  String get mirrorsTitle => 'Acceleration mirrors';

  @override
  String get mirrorAdd => 'Add mirror';

  @override
  String get mirrorEdit => 'Edit mirror';

  @override
  String get mirrorName => 'Name';

  @override
  String get mirrorPrefix => 'Acceleration prefix (ends with /)';

  @override
  String get mirrorDelete => 'Delete mirror';

  @override
  String mirrorDeleteConfirm(String name) {
    return 'Delete mirror $name?';
  }

  @override
  String get mirrorLatency => 'Latency';

  @override
  String get mirrorBuiltin => 'Built-in';

  @override
  String get mirrorUnavailable => 'Unavailable';

  @override
  String get mirrorEnabled => 'Enabled';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get delete => 'Delete';

  @override
  String get nameRequired => 'Name is required';

  @override
  String get prefixInvalid => 'Prefix must start with http(s)://';

  @override
  String get proxyTitle => 'Proxy settings';

  @override
  String get proxyHint =>
      'HTTP(S) and SOCKS5 are supported. Downloads and probing use this proxy.';

  @override
  String get proxySaved => 'Proxy saved';

  @override
  String get browserTitle => 'Browser';

  @override
  String get browserHint => 'Enter a GitHub link';

  @override
  String get browserMirrorMode => 'Mirror';

  @override
  String get browserBoostMode => 'Boost';

  @override
  String get browserOriginalMode => 'Original';

  @override
  String get browserDownloadBanner => 'GitHub resource detected';

  @override
  String get browserDownloadNow => 'Download via mirror';

  @override
  String get browserOpenExternal => 'Open in system browser';

  @override
  String get browserWebUnsupported =>
      'In-app browser is unavailable on this platform; opening the system browser.';

  @override
  String get updateChecking => 'Checking…';

  @override
  String updateAvailable(String tag) {
    return 'New version $tag';
  }

  @override
  String get updateLatest => 'Already up to date';

  @override
  String get updateFailed => 'Update check failed';

  @override
  String get updateUnsupported => 'This source cannot be updated';

  @override
  String get assetMissing => 'New release has no asset with the same name';

  @override
  String get notifChannelName => 'Download notifications';

  @override
  String notifDownloading(String name) {
    return 'Downloading $name';
  }

  @override
  String get notifCompleted => 'Download completed';

  @override
  String get notifFailed => 'Download failed';

  @override
  String get deleteTaskPrompt =>
      'Delete only the download record, or remove the downloaded file as well?';

  @override
  String get deleteTaskOnly => 'Record only';

  @override
  String get deleteTaskOnlyHint => 'Keep the downloaded file where it is';

  @override
  String get deleteTaskAndFile => 'Record and file';

  @override
  String get deleteTaskAndFileHint => 'Also delete the downloaded file';

  @override
  String get fileDeleteFailed => 'The file could not be deleted';

  @override
  String get installPermissionNeeded =>
      'Allow installing unknown apps, then tap Install again';

  @override
  String get installFailed => 'Couldn\'t start the installer';

  @override
  String get errorGeneric => 'Something went wrong';

  @override
  String get copied => 'Copied';

  @override
  String get logsEmpty => 'No logs yet';

  @override
  String get taskNotFound => 'Task not found';

  @override
  String get settingsAppearanceDesc => 'Style, palette and brightness';

  @override
  String get settingsDownloadDesc => 'Threads, retries, speed limit and folder';

  @override
  String get settingsNetworkDesc => 'Probing, timeout, proxy and mirrors';

  @override
  String get settingsAboutDesc => 'Version, credits, copyright and logs';

  @override
  String get settingsCredits => 'Credits';

  @override
  String get settingsCreditsBody =>
      'Built with Flutter and Riverpod, together with flutter_miuix, flutter_inappwebview, dynamic_color, intl, url_launcher, share_plus, open_filex, path_provider, shared_preferences, flutter_secure_storage and crypto. Thanks to their maintainers, to Cloudflare, Google and Aliyun for their public DoH services, and to the public GitHub mirror providers who keep open source reachable.';

  @override
  String get externalDownloadTitle => 'This link needs your browser';

  @override
  String get externalDownloadBody =>
      'In-app downloads only support GitHub domains (github.com, raw.githubusercontent.com, ...). Open it in your browser instead?';

  @override
  String get externalDownloadOpen => 'Open in browser';

  @override
  String get settingsCopyright => 'Copyright';

  @override
  String get settingsCopyrightBody =>
      '© 2026 GitHub Boost. All rights reserved. This app only accelerates publicly accessible GitHub resources — please follow each repository\'s license.';

  @override
  String get settingsSaveDirDefault => 'Downloads/GithubBoostDownloader';

  @override
  String get settingsSaveDirHint =>
      'Files are stored in the system Downloads folder by default.';

  @override
  String get settingsPickFolder => 'Change folder';

  @override
  String get settingsFolderPicked => 'Download folder saved';

  @override
  String get settingsFolderPickFailed => 'That folder cannot be used';

  @override
  String get settingsResetFolder => 'Use system default';

  @override
  String get browserSearchTitle => 'Search GitHub';

  @override
  String get browserSearchHint => 'Repositories, code or issues';

  @override
  String get browserSearchType => 'Search in';

  @override
  String get searchTypeCode => 'Code';

  @override
  String get searchTypeRepositories => 'Repositories';

  @override
  String get searchTypeIssues => 'Issues';

  @override
  String get browserSearchButton => 'Search';

  @override
  String get browserBackToSearch => 'Back to search';

  @override
  String get downloadOptionsTitle => 'Download options';

  @override
  String get downloadOptionsFileName => 'File name';

  @override
  String get downloadOptionsThreads => 'Threads';

  @override
  String get downloadOptionsSegments => 'Segments';

  @override
  String get downloadOptionsThreadsHint =>
      'Parallel connections; also the number of segments.';

  @override
  String get downloadOptionsSegmentsHint =>
      'How many parts the file is split into.';

  @override
  String get downloadOptionsSaveTo => 'Save to';

  @override
  String get downloadOptionsStart => 'Start download';

  @override
  String get downloadOptionsChangeFolder => 'Change';

  @override
  String get downloadOptionsInvalidName => 'File name cannot be empty';

  @override
  String get downloadOptionsLink => 'Download link';

  @override
  String get copyLink => 'Copy link';

  @override
  String get actionUpdate => 'Update';

  @override
  String get actionArchive => 'Archive';

  @override
  String get actionUnarchive => 'Unarchive';

  @override
  String get selectAll => 'Select all';

  @override
  String get clearSelection => 'Clear selection';

  @override
  String selectedCount(int count) {
    return '$count selected';
  }

  @override
  String get sectionArchived => 'Archived';

  @override
  String batchTasks(int count) {
    return '$count tasks';
  }

  @override
  String archiveDone(int count) {
    return '$count tasks archived';
  }

  @override
  String get updateDialogTitle => 'New version found';

  @override
  String updateDialogBody(String current, String latest) {
    return 'Current $current, latest $latest. Download the latest version now?';
  }

  @override
  String get updateDeleteOld => 'Delete the old version';

  @override
  String get updateDeleteOldHint =>
      'The old file is removed once the new download finishes';

  @override
  String get browserTabs => 'Tabs';

  @override
  String get browserNewTab => 'New tab';

  @override
  String get browserCloseTab => 'Close tab';

  @override
  String get browserErrorTitle => 'This page can\'t be reached';

  @override
  String get browserErrorHint => 'Check your network or try mirror mode.';

  @override
  String get browserRetry => 'Retry';

  @override
  String get browserPullRefreshHint => 'Pull down to refresh';

  @override
  String get downloadOptionsThreadsEqualsSegments =>
      'Threads equal segments; adjust in Settings → Downloads.';

  @override
  String get settingsBrowser => 'Browser';

  @override
  String get settingsKeepBrowserSession => 'Keep browser page after exit';

  @override
  String get settingsKeepBrowserSessionDesc =>
      'Restore the last visited page and tabs when the app reopens.';

  @override
  String get settingsDnsOptimize => 'DNS optimization';

  @override
  String get settingsDnsOptimizeDesc =>
      'Pick the fastest reachable GitHub IP for the built-in browser';

  @override
  String get settingsDnsEnable => 'Smart IP acceleration';

  @override
  String get settingsDnsEnableDesc =>
      'Route the built-in browser through a local proxy that uses DoH-selected GitHub IPs.';

  @override
  String get settingsDnsProvider => 'DNS provider';

  @override
  String get settingsDnsProviderCloudflare => 'Cloudflare';

  @override
  String get settingsDnsProviderGoogle => 'Google';

  @override
  String get settingsDnsProviderAliyun => 'Aliyun DNS';

  @override
  String get settingsDnsProviderCustom => 'Custom DoH';

  @override
  String get settingsDnsCustomUrl => 'Custom DoH endpoint';

  @override
  String get settingsDnsCustomUrlHint =>
      'For example https://dns.example.com/resolve. The name and type query parameters are appended automatically.';

  @override
  String get settingsDnsSaved => 'Saved';

  @override
  String get settingsDnsResult => 'Probe results';

  @override
  String get settingsDnsProxyStatus => 'Proxy status';

  @override
  String settingsDnsProxyRunning(int port) {
    return 'Running on 127.0.0.1:$port';
  }

  @override
  String get settingsDnsProxyOff => 'Not enabled';

  @override
  String get settingsDnsLastProbe => 'Last probe';

  @override
  String get settingsDnsNever => 'Not probed yet';

  @override
  String get settingsDnsProbe => 'Probe now';

  @override
  String get settingsDnsProbing => 'Probing...';

  @override
  String get settingsDnsDisabledHint =>
      'Enable smart IP acceleration to probe and apply the best IPs in the background.';

  @override
  String get settingsDnsUnsupported =>
      'This platform or WebView version does not support local proxy acceleration.';

  @override
  String get settingsDnsHosts => 'Optimized hosts';

  @override
  String settingsDnsCandidates(int count) {
    return '$count candidates';
  }

  @override
  String get settingsDnsNoIp => 'No reachable IP';

  @override
  String get settingsDnsEnabled => 'Enabled';

  @override
  String get settingsDnsDisabled => 'Disabled';
}
