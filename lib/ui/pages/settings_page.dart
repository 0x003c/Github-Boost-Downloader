import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/settings_defaults.dart';
import '../../data/models/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/providers.dart';
import '../widgets/setting_widgets.dart';
import 'about_page.dart';
import 'settings_appearance_page.dart';
import 'settings_download_page.dart';
import 'settings_network_page.dart';

/// 设置主页：只保留语言与各二级入口，其余参数分组进入独立页面。
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);
    final MirrorsState mirrors = ref.watch(mirrorsProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final SettingsNotifier notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
        children: <Widget>[
          Padding(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + 28,
              bottom: 18,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.settingsTitle, style: theme.textTheme.headlineLarge),
                const SizedBox(height: 4),
                Text(l10n.appTagline, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          SettingsSection(
            title: l10n.settingsLanguage,
            icon: Icons.translate_rounded,
            children: <Widget>[
              DropdownSettingTile<String>(
                label: l10n.settingsLanguage,
                icon: Icons.language_rounded,
                values: AppLanguage.values,
                labels: <String>[
                  l10n.langSystem,
                  l10n.langZhHans,
                  l10n.langZhHant,
                  l10n.langEn,
                ],
                value: settings.languageCode,
                onChanged: (String value) => notifier.patch(
                  (AppSettings s) => s.copyWith(languageCode: value),
                ),
              ),
            ],
          ),
          SettingsSection(
            title: l10n.settingsBrowser,
            icon: Icons.travel_explore_rounded,
            children: <Widget>[
              SwitchSettingTile(
                label: l10n.settingsKeepBrowserSession,
                description: l10n.settingsKeepBrowserSessionDesc,
                icon: Icons.restore_rounded,
                value: settings.keepBrowserSession,
                onChanged: (bool value) => notifier.patch(
                  (AppSettings s) => s.copyWith(keepBrowserSession: value),
                ),
              ),
            ],
          ),
          SettingsSection(
            title: l10n.settingsTitle,
            icon: Icons.tune_rounded,
            children: <Widget>[
              _NavTile(
                icon: Icons.palette_rounded,
                label: l10n.settingsAppearance,
                description: l10n.settingsAppearanceDesc,
                value: settings.style == ThemeStyleOption.miuix
                    ? l10n.styleMiuix
                    : l10n.styleMaterial,
                onTap: () => _push(context, const SettingsAppearancePage()),
              ),
              _NavTile(
                icon: Icons.download_rounded,
                label: l10n.settingsDownload,
                description: l10n.settingsDownloadDesc,
                value: '${settings.threadCount}',
                onTap: () => _push(context, const SettingsDownloadPage()),
              ),
              _NavTile(
                icon: Icons.wifi_tethering_rounded,
                label: l10n.settingsNetwork,
                description: l10n.settingsNetworkDesc,
                value: mirrors.best?.name ?? l10n.mirrorNone,
                onTap: () => _push(context, const SettingsNetworkPage()),
              ),
              _NavTile(
                icon: Icons.info_outline_rounded,
                label: l10n.settingsAbout,
                description: l10n.settingsAboutDesc,
                value: '1.0.0',
                onTap: () => _push(context, const AboutPage()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (BuildContext context) => page),
    );
  }
}

/// 二级页面入口行。
class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.label,
    required this.description,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String description;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: theme.colorScheme.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(label, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              value,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
