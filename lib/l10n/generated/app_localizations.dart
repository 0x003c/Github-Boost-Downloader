import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'GitHub Boost'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Accelerated downloads via China mirrors'**
  String get appTagline;

  /// No description provided for @tabDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get tabDownloads;

  /// No description provided for @tabBrowser.
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get tabBrowser;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @mirrorStatus.
  ///
  /// In en, this message translates to:
  /// **'Acceleration mirror'**
  String get mirrorStatus;

  /// No description provided for @mirrorBest.
  ///
  /// In en, this message translates to:
  /// **'Best available'**
  String get mirrorBest;

  /// No description provided for @mirrorProbing.
  ///
  /// In en, this message translates to:
  /// **'Probing…'**
  String get mirrorProbing;

  /// No description provided for @mirrorRefresh.
  ///
  /// In en, this message translates to:
  /// **'Re-probe mirrors'**
  String get mirrorRefresh;

  /// No description provided for @mirrorNone.
  ///
  /// In en, this message translates to:
  /// **'No available mirror'**
  String get mirrorNone;

  /// No description provided for @mirrorCount.
  ///
  /// In en, this message translates to:
  /// **'{available}/{total} online'**
  String mirrorCount(int available, int total);

  /// No description provided for @lastProbed.
  ///
  /// In en, this message translates to:
  /// **'Probed {time}'**
  String lastProbed(String time);

  /// No description provided for @mirrorDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get mirrorDirect;

  /// No description provided for @urlInputHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a GitHub link, e.g. https://github.com/owner/repo/releases/download/v1.0.0/app.apk'**
  String get urlInputHint;

  /// No description provided for @startDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get startDownload;

  /// No description provided for @downloadShort.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadShort;

  /// No description provided for @invalidLink.
  ///
  /// In en, this message translates to:
  /// **'Not a valid GitHub link'**
  String get invalidLink;

  /// No description provided for @useMirror.
  ///
  /// In en, this message translates to:
  /// **'Use acceleration mirror'**
  String get useMirror;

  /// No description provided for @downloadStarted.
  ///
  /// In en, this message translates to:
  /// **'Added to download queue'**
  String get downloadStarted;

  /// No description provided for @sectionActive.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get sectionActive;

  /// No description provided for @sectionCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get sectionCompleted;

  /// No description provided for @taskSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} downloads · pull down to re-probe mirrors'**
  String taskSummary(int count);

  /// No description provided for @emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No downloads yet'**
  String get emptyTitle;

  /// No description provided for @emptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Paste a GitHub release asset, raw file or archive link — the app picks the fastest China mirror automatically.'**
  String get emptySubtitle;

  /// No description provided for @emptyHint.
  ///
  /// In en, this message translates to:
  /// **'You can also share a GitHub link from another app to this one.'**
  String get emptyHint;

  /// No description provided for @browseNow.
  ///
  /// In en, this message translates to:
  /// **'Open in-app browser'**
  String get browseNow;

  /// No description provided for @statusQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get statusQueued;

  /// No description provided for @statusProbing.
  ///
  /// In en, this message translates to:
  /// **'Probing'**
  String get statusProbing;

  /// No description provided for @statusDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get statusDownloading;

  /// No description provided for @statusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get statusPaused;

  /// No description provided for @statusMerging.
  ///
  /// In en, this message translates to:
  /// **'Merging'**
  String get statusMerging;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @statusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get statusFailed;

  /// No description provided for @statusCanceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get statusCanceled;

  /// No description provided for @actionPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get actionPause;

  /// No description provided for @actionResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get actionResume;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get actionRetry;

  /// No description provided for @actionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get actionOpen;

  /// No description provided for @actionShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get actionShare;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionCheckUpdate.
  ///
  /// In en, this message translates to:
  /// **'Check update'**
  String get actionCheckUpdate;

  /// No description provided for @actionInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get actionInstall;

  /// No description provided for @actionRedownload.
  ///
  /// In en, this message translates to:
  /// **'Download again'**
  String get actionRedownload;

  /// No description provided for @speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// No description provided for @eta.
  ///
  /// In en, this message translates to:
  /// **'ETA'**
  String get eta;

  /// No description provided for @size.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get size;

  /// No description provided for @downloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloaded;

  /// No description provided for @threads.
  ///
  /// In en, this message translates to:
  /// **'Threads'**
  String get threads;

  /// No description provided for @segments.
  ///
  /// In en, this message translates to:
  /// **'Segments'**
  String get segments;

  /// No description provided for @retryCount.
  ///
  /// In en, this message translates to:
  /// **'Retries'**
  String get retryCount;

  /// No description provided for @timeoutSeconds.
  ///
  /// In en, this message translates to:
  /// **'Timeout'**
  String get timeoutSeconds;

  /// No description provided for @detailTitle.
  ///
  /// In en, this message translates to:
  /// **'Task details'**
  String get detailTitle;

  /// No description provided for @detailSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get detailSource;

  /// No description provided for @detailRepo.
  ///
  /// In en, this message translates to:
  /// **'Repository'**
  String get detailRepo;

  /// No description provided for @detailTag.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get detailTag;

  /// No description provided for @detailMirror.
  ///
  /// In en, this message translates to:
  /// **'Mirror'**
  String get detailMirror;

  /// No description provided for @detailParams.
  ///
  /// In en, this message translates to:
  /// **'Parameters used'**
  String get detailParams;

  /// No description provided for @detailOriginalUrl.
  ///
  /// In en, this message translates to:
  /// **'Original URL'**
  String get detailOriginalUrl;

  /// No description provided for @detailSegments.
  ///
  /// In en, this message translates to:
  /// **'Segment progress'**
  String get detailSegments;

  /// No description provided for @segmentIndex.
  ///
  /// In en, this message translates to:
  /// **'Segment {index}'**
  String segmentIndex(int index);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsStyle.
  ///
  /// In en, this message translates to:
  /// **'UI style'**
  String get settingsStyle;

  /// No description provided for @styleMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material Expressive'**
  String get styleMaterial;

  /// No description provided for @styleMiuix.
  ///
  /// In en, this message translates to:
  /// **'Miuix'**
  String get styleMiuix;

  /// No description provided for @settingsPalette.
  ///
  /// In en, this message translates to:
  /// **'Color palette'**
  String get settingsPalette;

  /// No description provided for @settingsPaletteSystem.
  ///
  /// In en, this message translates to:
  /// **'System dynamic color'**
  String get settingsPaletteSystem;

  /// No description provided for @settingsThemeMode.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get settingsThemeMode;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @langSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get langSystem;

  /// No description provided for @langZhHans.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get langZhHans;

  /// No description provided for @langZhHant.
  ///
  /// In en, this message translates to:
  /// **'繁體中文'**
  String get langZhHant;

  /// No description provided for @langEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get langEn;

  /// No description provided for @settingsDownload.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get settingsDownload;

  /// No description provided for @settingsSaveDir.
  ///
  /// In en, this message translates to:
  /// **'Save folder'**
  String get settingsSaveDir;

  /// No description provided for @settingsSegments.
  ///
  /// In en, this message translates to:
  /// **'Parallel segments'**
  String get settingsSegments;

  /// No description provided for @settingsSegmentsHint.
  ///
  /// In en, this message translates to:
  /// **'Number of segments downloaded at the same time. 1 means single thread.'**
  String get settingsSegmentsHint;

  /// No description provided for @settingsRetries.
  ///
  /// In en, this message translates to:
  /// **'Download retries'**
  String get settingsRetries;

  /// No description provided for @settingsSpeedLimit.
  ///
  /// In en, this message translates to:
  /// **'Speed limit'**
  String get settingsSpeedLimit;

  /// No description provided for @settingsConcurrency.
  ///
  /// In en, this message translates to:
  /// **'Concurrent tasks'**
  String get settingsConcurrency;

  /// No description provided for @settingsNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network & probing'**
  String get settingsNetwork;

  /// No description provided for @settingsProbeConcurrency.
  ///
  /// In en, this message translates to:
  /// **'Probe concurrency'**
  String get settingsProbeConcurrency;

  /// No description provided for @settingsProbeConcurrencyHint.
  ///
  /// In en, this message translates to:
  /// **'How many mirrors are probed simultaneously.'**
  String get settingsProbeConcurrencyHint;

  /// No description provided for @settingsTimeout.
  ///
  /// In en, this message translates to:
  /// **'Request timeout'**
  String get settingsTimeout;

  /// No description provided for @settingsTimeoutHint.
  ///
  /// In en, this message translates to:
  /// **'Seconds, used for probing and download connections.'**
  String get settingsTimeoutHint;

  /// No description provided for @secondsValue.
  ///
  /// In en, this message translates to:
  /// **'{value}s'**
  String secondsValue(int value);

  /// No description provided for @settingsProxy.
  ///
  /// In en, this message translates to:
  /// **'Local proxy'**
  String get settingsProxy;

  /// No description provided for @settingsProxyNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get settingsProxyNone;

  /// No description provided for @settingsProxyHttp.
  ///
  /// In en, this message translates to:
  /// **'HTTP'**
  String get settingsProxyHttp;

  /// No description provided for @settingsProxyHttps.
  ///
  /// In en, this message translates to:
  /// **'HTTPS'**
  String get settingsProxyHttps;

  /// No description provided for @settingsProxySocks5.
  ///
  /// In en, this message translates to:
  /// **'SOCKS5'**
  String get settingsProxySocks5;

  /// No description provided for @settingsProxyHost.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get settingsProxyHost;

  /// No description provided for @settingsProxyPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get settingsProxyPort;

  /// No description provided for @settingsProxyUser.
  ///
  /// In en, this message translates to:
  /// **'Username (optional)'**
  String get settingsProxyUser;

  /// No description provided for @settingsProxyPassword.
  ///
  /// In en, this message translates to:
  /// **'Password (optional)'**
  String get settingsProxyPassword;

  /// No description provided for @settingsTestConnection.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get settingsTestConnection;

  /// No description provided for @testing.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get testing;

  /// No description provided for @testSuccess.
  ///
  /// In en, this message translates to:
  /// **'Connected in {ms} ms'**
  String testSuccess(int ms);

  /// No description provided for @testFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed: {message}'**
  String testFailed(String message);

  /// No description provided for @settingsMirrors.
  ///
  /// In en, this message translates to:
  /// **'Acceleration mirrors'**
  String get settingsMirrors;

  /// No description provided for @settingsMirrorsHint.
  ///
  /// In en, this message translates to:
  /// **'{count} enabled'**
  String settingsMirrorsHint(int count);

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// No description provided for @settingsLogs.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic logs'**
  String get settingsLogs;

  /// No description provided for @settingsClearLogs.
  ///
  /// In en, this message translates to:
  /// **'Clear logs'**
  String get settingsClearLogs;

  /// No description provided for @settingsToken.
  ///
  /// In en, this message translates to:
  /// **'GitHub token'**
  String get settingsToken;

  /// No description provided for @tokenHint.
  ///
  /// In en, this message translates to:
  /// **'Used for update checks to avoid API rate limits'**
  String get tokenHint;

  /// No description provided for @unlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get unlimited;

  /// No description provided for @paletteIndigo.
  ///
  /// In en, this message translates to:
  /// **'Indigo'**
  String get paletteIndigo;

  /// No description provided for @paletteOcean.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get paletteOcean;

  /// No description provided for @paletteMint.
  ///
  /// In en, this message translates to:
  /// **'Mint'**
  String get paletteMint;

  /// No description provided for @paletteSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get paletteSunset;

  /// No description provided for @paletteRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get paletteRose;

  /// No description provided for @paletteForest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get paletteForest;

  /// No description provided for @mirrorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Acceleration mirrors'**
  String get mirrorsTitle;

  /// No description provided for @mirrorAdd.
  ///
  /// In en, this message translates to:
  /// **'Add mirror'**
  String get mirrorAdd;

  /// No description provided for @mirrorEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit mirror'**
  String get mirrorEdit;

  /// No description provided for @mirrorName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get mirrorName;

  /// No description provided for @mirrorPrefix.
  ///
  /// In en, this message translates to:
  /// **'Acceleration prefix (ends with /)'**
  String get mirrorPrefix;

  /// No description provided for @mirrorDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete mirror'**
  String get mirrorDelete;

  /// No description provided for @mirrorDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete mirror {name}?'**
  String mirrorDeleteConfirm(String name);

  /// No description provided for @mirrorLatency.
  ///
  /// In en, this message translates to:
  /// **'Latency'**
  String get mirrorLatency;

  /// No description provided for @mirrorBuiltin.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get mirrorBuiltin;

  /// No description provided for @mirrorUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get mirrorUnavailable;

  /// No description provided for @mirrorEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get mirrorEnabled;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get nameRequired;

  /// No description provided for @prefixInvalid.
  ///
  /// In en, this message translates to:
  /// **'Prefix must start with http(s)://'**
  String get prefixInvalid;

  /// No description provided for @proxyTitle.
  ///
  /// In en, this message translates to:
  /// **'Proxy settings'**
  String get proxyTitle;

  /// No description provided for @proxyHint.
  ///
  /// In en, this message translates to:
  /// **'HTTP(S) and SOCKS5 are supported. Downloads and probing use this proxy.'**
  String get proxyHint;

  /// No description provided for @proxySaved.
  ///
  /// In en, this message translates to:
  /// **'Proxy saved'**
  String get proxySaved;

  /// No description provided for @browserTitle.
  ///
  /// In en, this message translates to:
  /// **'Browser'**
  String get browserTitle;

  /// No description provided for @browserHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a GitHub link'**
  String get browserHint;

  /// No description provided for @browserMirrorMode.
  ///
  /// In en, this message translates to:
  /// **'Mirror'**
  String get browserMirrorMode;

  /// No description provided for @browserBoostMode.
  ///
  /// In en, this message translates to:
  /// **'Boost'**
  String get browserBoostMode;

  /// No description provided for @browserOriginalMode.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get browserOriginalMode;

  /// No description provided for @browserDownloadBanner.
  ///
  /// In en, this message translates to:
  /// **'GitHub resource detected'**
  String get browserDownloadBanner;

  /// No description provided for @browserDownloadNow.
  ///
  /// In en, this message translates to:
  /// **'Download via mirror'**
  String get browserDownloadNow;

  /// No description provided for @browserOpenExternal.
  ///
  /// In en, this message translates to:
  /// **'Open in system browser'**
  String get browserOpenExternal;

  /// No description provided for @browserWebUnsupported.
  ///
  /// In en, this message translates to:
  /// **'In-app browser is unavailable on this platform; opening the system browser.'**
  String get browserWebUnsupported;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get updateChecking;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'New version {tag}'**
  String updateAvailable(String tag);

  /// No description provided for @updateLatest.
  ///
  /// In en, this message translates to:
  /// **'Already up to date'**
  String get updateLatest;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update check failed'**
  String get updateFailed;

  /// No description provided for @updateUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This source cannot be updated'**
  String get updateUnsupported;

  /// No description provided for @assetMissing.
  ///
  /// In en, this message translates to:
  /// **'New release has no asset with the same name'**
  String get assetMissing;

  /// No description provided for @notifChannelName.
  ///
  /// In en, this message translates to:
  /// **'Download notifications'**
  String get notifChannelName;

  /// No description provided for @notifDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {name}'**
  String notifDownloading(String name);

  /// No description provided for @notifCompleted.
  ///
  /// In en, this message translates to:
  /// **'Download completed'**
  String get notifCompleted;

  /// No description provided for @notifFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get notifFailed;

  /// No description provided for @deleteTaskPrompt.
  ///
  /// In en, this message translates to:
  /// **'Delete only the download record, or remove the downloaded file as well?'**
  String get deleteTaskPrompt;

  /// No description provided for @deleteTaskOnly.
  ///
  /// In en, this message translates to:
  /// **'Record only'**
  String get deleteTaskOnly;

  /// No description provided for @deleteTaskOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Keep the downloaded file where it is'**
  String get deleteTaskOnlyHint;

  /// No description provided for @deleteTaskAndFile.
  ///
  /// In en, this message translates to:
  /// **'Record and file'**
  String get deleteTaskAndFile;

  /// No description provided for @deleteTaskAndFileHint.
  ///
  /// In en, this message translates to:
  /// **'Also delete the downloaded file'**
  String get deleteTaskAndFileHint;

  /// No description provided for @fileDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be deleted'**
  String get fileDeleteFailed;

  /// No description provided for @installPermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow installing unknown apps, then tap Install again'**
  String get installPermissionNeeded;

  /// No description provided for @installFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start the installer'**
  String get installFailed;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorGeneric;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @logsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No logs yet'**
  String get logsEmpty;

  /// No description provided for @taskNotFound.
  ///
  /// In en, this message translates to:
  /// **'Task not found'**
  String get taskNotFound;

  /// No description provided for @settingsAppearanceDesc.
  ///
  /// In en, this message translates to:
  /// **'Style, palette and brightness'**
  String get settingsAppearanceDesc;

  /// No description provided for @settingsDownloadDesc.
  ///
  /// In en, this message translates to:
  /// **'Threads, retries, speed limit and folder'**
  String get settingsDownloadDesc;

  /// No description provided for @settingsNetworkDesc.
  ///
  /// In en, this message translates to:
  /// **'Probing, timeout, proxy and mirrors'**
  String get settingsNetworkDesc;

  /// No description provided for @settingsAboutDesc.
  ///
  /// In en, this message translates to:
  /// **'Version, credits, copyright and logs'**
  String get settingsAboutDesc;

  /// No description provided for @settingsCredits.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get settingsCredits;

  /// No description provided for @settingsCreditsBody.
  ///
  /// In en, this message translates to:
  /// **'Built with Flutter and Riverpod, together with flutter_miuix, flutter_inappwebview, dynamic_color, intl, url_launcher, share_plus, open_filex, path_provider, shared_preferences, flutter_secure_storage and crypto. Thanks to their maintainers, to Cloudflare, Google and Aliyun for their public DoH services, and to the public GitHub mirror providers who keep open source reachable.'**
  String get settingsCreditsBody;

  /// Title of the dialog shown when a non-GitHub link cannot use in-app download
  ///
  /// In en, this message translates to:
  /// **'This link needs your browser'**
  String get externalDownloadTitle;

  /// Body of the dialog explaining that in-app downloads only support GitHub domains
  ///
  /// In en, this message translates to:
  /// **'In-app downloads only support GitHub domains (github.com, raw.githubusercontent.com, ...). Open it in your browser instead?'**
  String get externalDownloadBody;

  /// Button in the dialog that opens the link with the system browser
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get externalDownloadOpen;

  /// No description provided for @settingsCopyright.
  ///
  /// In en, this message translates to:
  /// **'Copyright'**
  String get settingsCopyright;

  /// No description provided for @settingsCopyrightBody.
  ///
  /// In en, this message translates to:
  /// **'© 2026 GitHub Boost. All rights reserved. This app only accelerates publicly accessible GitHub resources — please follow each repository\'s license.'**
  String get settingsCopyrightBody;

  /// No description provided for @settingsSaveDirDefault.
  ///
  /// In en, this message translates to:
  /// **'Downloads/GithubBoostDownloader'**
  String get settingsSaveDirDefault;

  /// No description provided for @settingsSaveDirHint.
  ///
  /// In en, this message translates to:
  /// **'Files are stored in the system Downloads folder by default.'**
  String get settingsSaveDirHint;

  /// No description provided for @settingsPickFolder.
  ///
  /// In en, this message translates to:
  /// **'Change folder'**
  String get settingsPickFolder;

  /// No description provided for @settingsFolderPicked.
  ///
  /// In en, this message translates to:
  /// **'Download folder saved'**
  String get settingsFolderPicked;

  /// No description provided for @settingsFolderPickFailed.
  ///
  /// In en, this message translates to:
  /// **'That folder cannot be used'**
  String get settingsFolderPickFailed;

  /// No description provided for @settingsResetFolder.
  ///
  /// In en, this message translates to:
  /// **'Use system default'**
  String get settingsResetFolder;

  /// No description provided for @browserSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search GitHub'**
  String get browserSearchTitle;

  /// No description provided for @browserSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Repositories, code or issues'**
  String get browserSearchHint;

  /// No description provided for @browserSearchType.
  ///
  /// In en, this message translates to:
  /// **'Search in'**
  String get browserSearchType;

  /// No description provided for @searchTypeCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get searchTypeCode;

  /// No description provided for @searchTypeRepositories.
  ///
  /// In en, this message translates to:
  /// **'Repositories'**
  String get searchTypeRepositories;

  /// No description provided for @searchTypeIssues.
  ///
  /// In en, this message translates to:
  /// **'Issues'**
  String get searchTypeIssues;

  /// No description provided for @browserSearchButton.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get browserSearchButton;

  /// No description provided for @browserBackToSearch.
  ///
  /// In en, this message translates to:
  /// **'Back to search'**
  String get browserBackToSearch;

  /// No description provided for @downloadOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Download options'**
  String get downloadOptionsTitle;

  /// No description provided for @downloadOptionsFileName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get downloadOptionsFileName;

  /// No description provided for @downloadOptionsThreads.
  ///
  /// In en, this message translates to:
  /// **'Threads'**
  String get downloadOptionsThreads;

  /// No description provided for @downloadOptionsSegments.
  ///
  /// In en, this message translates to:
  /// **'Segments'**
  String get downloadOptionsSegments;

  /// No description provided for @downloadOptionsThreadsHint.
  ///
  /// In en, this message translates to:
  /// **'Parallel connections; also the number of segments.'**
  String get downloadOptionsThreadsHint;

  /// No description provided for @downloadOptionsSegmentsHint.
  ///
  /// In en, this message translates to:
  /// **'How many parts the file is split into.'**
  String get downloadOptionsSegmentsHint;

  /// No description provided for @downloadOptionsSaveTo.
  ///
  /// In en, this message translates to:
  /// **'Save to'**
  String get downloadOptionsSaveTo;

  /// No description provided for @downloadOptionsStart.
  ///
  /// In en, this message translates to:
  /// **'Start download'**
  String get downloadOptionsStart;

  /// No description provided for @downloadOptionsChangeFolder.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get downloadOptionsChangeFolder;

  /// No description provided for @downloadOptionsInvalidName.
  ///
  /// In en, this message translates to:
  /// **'File name cannot be empty'**
  String get downloadOptionsInvalidName;

  /// No description provided for @downloadOptionsLink.
  ///
  /// In en, this message translates to:
  /// **'Download link'**
  String get downloadOptionsLink;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @actionUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get actionUpdate;

  /// No description provided for @actionArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get actionArchive;

  /// No description provided for @actionUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get actionUnarchive;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @clearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get clearSelection;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectedCount(int count);

  /// No description provided for @sectionArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get sectionArchived;

  /// No description provided for @batchTasks.
  ///
  /// In en, this message translates to:
  /// **'{count} tasks'**
  String batchTasks(int count);

  /// No description provided for @archiveDone.
  ///
  /// In en, this message translates to:
  /// **'{count} tasks archived'**
  String archiveDone(int count);

  /// No description provided for @updateDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'New version found'**
  String get updateDialogTitle;

  /// No description provided for @updateDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Current {current}, latest {latest}. Download the latest version now?'**
  String updateDialogBody(String current, String latest);

  /// No description provided for @updateDeleteOld.
  ///
  /// In en, this message translates to:
  /// **'Delete the old version'**
  String get updateDeleteOld;

  /// No description provided for @updateDeleteOldHint.
  ///
  /// In en, this message translates to:
  /// **'The old file is removed once the new download finishes'**
  String get updateDeleteOldHint;

  /// No description provided for @browserTabs.
  ///
  /// In en, this message translates to:
  /// **'Tabs'**
  String get browserTabs;

  /// No description provided for @browserNewTab.
  ///
  /// In en, this message translates to:
  /// **'New tab'**
  String get browserNewTab;

  /// No description provided for @browserCloseTab.
  ///
  /// In en, this message translates to:
  /// **'Close tab'**
  String get browserCloseTab;

  /// No description provided for @browserErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'This page can\'t be reached'**
  String get browserErrorTitle;

  /// No description provided for @browserErrorHint.
  ///
  /// In en, this message translates to:
  /// **'Check your network or try mirror mode.'**
  String get browserErrorHint;

  /// No description provided for @browserRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get browserRetry;

  /// No description provided for @browserPullRefreshHint.
  ///
  /// In en, this message translates to:
  /// **'Pull down to refresh'**
  String get browserPullRefreshHint;

  /// No description provided for @downloadOptionsThreadsEqualsSegments.
  ///
  /// In en, this message translates to:
  /// **'Threads equal segments; adjust in Settings → Downloads.'**
  String get downloadOptionsThreadsEqualsSegments;

  /// No description provided for @settingsBrowser.
  ///
  /// In en, this message translates to:
  /// **'Browser'**
  String get settingsBrowser;

  /// No description provided for @settingsKeepBrowserSession.
  ///
  /// In en, this message translates to:
  /// **'Keep browser page after exit'**
  String get settingsKeepBrowserSession;

  /// No description provided for @settingsKeepBrowserSessionDesc.
  ///
  /// In en, this message translates to:
  /// **'Restore the last visited page and tabs when the app reopens.'**
  String get settingsKeepBrowserSessionDesc;

  /// No description provided for @settingsDnsOptimize.
  ///
  /// In en, this message translates to:
  /// **'DNS optimization'**
  String get settingsDnsOptimize;

  /// No description provided for @settingsDnsOptimizeDesc.
  ///
  /// In en, this message translates to:
  /// **'Pick the fastest reachable GitHub IP for the built-in browser'**
  String get settingsDnsOptimizeDesc;

  /// No description provided for @settingsDnsEnable.
  ///
  /// In en, this message translates to:
  /// **'Smart IP acceleration'**
  String get settingsDnsEnable;

  /// No description provided for @settingsDnsEnableDesc.
  ///
  /// In en, this message translates to:
  /// **'Route the built-in browser through a local proxy that uses DoH-selected GitHub IPs.'**
  String get settingsDnsEnableDesc;

  /// No description provided for @settingsDnsProvider.
  ///
  /// In en, this message translates to:
  /// **'DNS provider'**
  String get settingsDnsProvider;

  /// No description provided for @settingsDnsProviderCloudflare.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare'**
  String get settingsDnsProviderCloudflare;

  /// No description provided for @settingsDnsProviderGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get settingsDnsProviderGoogle;

  /// No description provided for @settingsDnsProviderAliyun.
  ///
  /// In en, this message translates to:
  /// **'Aliyun DNS'**
  String get settingsDnsProviderAliyun;

  /// No description provided for @settingsDnsProviderCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom DoH'**
  String get settingsDnsProviderCustom;

  /// No description provided for @settingsDnsCustomUrl.
  ///
  /// In en, this message translates to:
  /// **'Custom DoH endpoint'**
  String get settingsDnsCustomUrl;

  /// No description provided for @settingsDnsCustomUrlHint.
  ///
  /// In en, this message translates to:
  /// **'For example https://dns.example.com/resolve. The name and type query parameters are appended automatically.'**
  String get settingsDnsCustomUrlHint;

  /// No description provided for @settingsDnsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get settingsDnsSaved;

  /// No description provided for @settingsDnsResult.
  ///
  /// In en, this message translates to:
  /// **'Probe results'**
  String get settingsDnsResult;

  /// No description provided for @settingsDnsProxyStatus.
  ///
  /// In en, this message translates to:
  /// **'Proxy status'**
  String get settingsDnsProxyStatus;

  /// No description provided for @settingsDnsProxyRunning.
  ///
  /// In en, this message translates to:
  /// **'Running on 127.0.0.1:{port}'**
  String settingsDnsProxyRunning(int port);

  /// No description provided for @settingsDnsProxyOff.
  ///
  /// In en, this message translates to:
  /// **'Not enabled'**
  String get settingsDnsProxyOff;

  /// No description provided for @settingsDnsLastProbe.
  ///
  /// In en, this message translates to:
  /// **'Last probe'**
  String get settingsDnsLastProbe;

  /// No description provided for @settingsDnsNever.
  ///
  /// In en, this message translates to:
  /// **'Not probed yet'**
  String get settingsDnsNever;

  /// No description provided for @settingsDnsProbe.
  ///
  /// In en, this message translates to:
  /// **'Probe now'**
  String get settingsDnsProbe;

  /// No description provided for @settingsDnsProbing.
  ///
  /// In en, this message translates to:
  /// **'Probing...'**
  String get settingsDnsProbing;

  /// No description provided for @settingsDnsDisabledHint.
  ///
  /// In en, this message translates to:
  /// **'Enable smart IP acceleration to probe and apply the best IPs in the background.'**
  String get settingsDnsDisabledHint;

  /// No description provided for @settingsDnsUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This platform or WebView version does not support local proxy acceleration.'**
  String get settingsDnsUnsupported;

  /// No description provided for @settingsDnsHosts.
  ///
  /// In en, this message translates to:
  /// **'Optimized hosts'**
  String get settingsDnsHosts;

  /// No description provided for @settingsDnsCandidates.
  ///
  /// In en, this message translates to:
  /// **'{count} candidates'**
  String settingsDnsCandidates(int count);

  /// No description provided for @settingsDnsNoIp.
  ///
  /// In en, this message translates to:
  /// **'No reachable IP'**
  String get settingsDnsNoIp;

  /// No description provided for @settingsDnsEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get settingsDnsEnabled;

  /// No description provided for @settingsDnsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get settingsDnsDisabled;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
