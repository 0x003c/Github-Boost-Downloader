import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/settings_defaults.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../platform/app_links.dart';
import '../../state/providers.dart';
import '../widgets/setting_widgets.dart';

/// 下载设置二级页：线程、分段、重试、限速与保存位置。
class SettingsDownloadPage extends ConsumerWidget {
  const SettingsDownloadPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SettingsNotifier notifier = ref.read(settingsProvider.notifier);
    final String folderLabel = settings.downloadTreeLabel?.isNotEmpty == true
        ? settings.downloadTreeLabel!
        : l10n.settingsSaveDirDefault;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsDownload)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: <Widget>[
          SettingsSection(
            title: l10n.settingsDownload,
            icon: Icons.download_rounded,
            children: <Widget>[
              SliderSettingTile(
                label: l10n.downloadOptionsThreads,
                description: l10n.downloadOptionsThreadsHint,
                icon: Icons.bolt_rounded,
                value: settings.threadCount.toDouble(),
                min: SettingLimits.segmentMin.toDouble(),
                max: SettingLimits.segmentMax.toDouble(),
                divisions: SettingLimits.segmentMax - SettingLimits.segmentMin,
                valueLabel: '${settings.threadCount}',
                onChanged: (double value) => notifier.patch(
                  (AppSettings s) => s.copyWith(threadCount: value.round()),
                ),
              ),
              SliderSettingTile(
                label: l10n.settingsRetries,
                icon: Icons.replay_rounded,
                value: settings.maxRetries.toDouble(),
                min: SettingLimits.retriesMin.toDouble(),
                max: SettingLimits.retriesMax.toDouble(),
                divisions: SettingLimits.retriesMax - SettingLimits.retriesMin,
                valueLabel: '${settings.maxRetries}',
                onChanged: (double value) => notifier.patch(
                  (AppSettings s) => s.copyWith(maxRetries: value.round()),
                ),
              ),
              SliderSettingTile(
                label: l10n.settingsConcurrency,
                icon: Icons.layers_rounded,
                value: settings.downloadConcurrency.toDouble(),
                min: SettingLimits.downloadConcurrencyMin.toDouble(),
                max: SettingLimits.downloadConcurrencyMax.toDouble(),
                divisions: SettingLimits.downloadConcurrencyMax -
                    SettingLimits.downloadConcurrencyMin,
                valueLabel: '${settings.downloadConcurrency}',
                onChanged: (double value) => notifier.patch(
                  (AppSettings s) =>
                      s.copyWith(downloadConcurrency: value.round()),
                ),
              ),
              SliderSettingTile(
                label: l10n.settingsSpeedLimit,
                icon: Icons.speed_rounded,
                value: settings.speedLimitKbps.toDouble(),
                min: SettingLimits.speedLimitMinKbps.toDouble(),
                max: SettingLimits.speedLimitMaxKbps.toDouble(),
                divisions: 100,
                valueLabel: Formatters.speedLimit(
                  settings.speedLimitKbps,
                  unlimited: l10n.unlimited,
                ),
                onChanged: (double value) => notifier.patch(
                  (AppSettings s) => s.copyWith(speedLimitKbps: value.round()),
                ),
              ),
            ],
          ),
          SettingsSection(
            title: l10n.settingsSaveDir,
            icon: Icons.folder_rounded,
            children: <Widget>[
              _FolderTile(
                label: l10n.settingsSaveDir,
                hint: l10n.settingsSaveDirHint,
                path: folderLabel,
                canPick: AppLinks.isSupported,
                isCustom: settings.downloadTreeUri != null,
                onPick: () => _pickFolder(context, ref),
                onReset: () => notifier.patch(
                  (AppSettings s) => s.copyWith(clearDownloadTree: true),
                ),
                pickLabel: l10n.settingsPickFolder,
                resetLabel: l10n.settingsResetFolder,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickFolder(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final PickedFolder? folder = await AppLinks.pickDownloadTree();
    if (folder == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.settingsFolderPickFailed)),
      );
      return;
    }
    await ref.read(settingsProvider.notifier).patch(
      (AppSettings s) => s.copyWith(
        downloadTreeUri: folder.uri,
        downloadTreeLabel: folder.label,
      ),
    );
    messenger.showSnackBar(SnackBar(content: Text(l10n.settingsFolderPicked)));
  }
}

/// 保存目录条目：路径独占一行，避免长路径折行到标签列。
class _FolderTile extends StatelessWidget {
  const _FolderTile({
    required this.label,
    required this.hint,
    required this.path,
    required this.canPick,
    required this.isCustom,
    required this.onPick,
    required this.onReset,
    required this.pickLabel,
    required this.resetLabel,
  });

  final String label;
  final String hint;
  final String path;
  final bool canPick;
  final bool isCustom;
  final VoidCallback onPick;
  final VoidCallback onReset;
  final String pickLabel;
  final String resetLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.download_for_offline_rounded,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label, style: theme.textTheme.titleSmall),
              ),
              if (isCustom)
                IconButton(
                  tooltip: resetLabel,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.restart_alt_rounded, size: 20),
                  onPressed: onReset,
                ),
              if (canPick)
                TextButton(
                  onPressed: onPick,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(pickLabel),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHigh.withValues(
                alpha: 0.5,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.folder_open_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    path,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(hint, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
