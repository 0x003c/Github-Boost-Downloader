import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/logger.dart';
import '../../data/models/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/providers.dart';
import '../widgets/setting_widgets.dart';
import 'logs_page.dart';

/// 关于二级页：版本、令牌、日志、鸣谢与版权声明。
class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsAbout)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: <Widget>[
          SettingsSection(
            title: l10n.settingsAbout,
            icon: Icons.info_outline_rounded,
            children: <Widget>[
              ValueSettingTile(
                label: l10n.settingsVersion,
                icon: Icons.tag_rounded,
                value: '1.0.0',
              ),
              ValueSettingTile(
                label: l10n.settingsToken,
                description: l10n.tokenHint,
                icon: Icons.key_rounded,
                value: (settings.githubToken ?? '').isEmpty ? '—' : '••••••',
                onTap: () => _editToken(context, ref),
              ),
              ValueSettingTile(
                label: l10n.settingsLogs,
                icon: Icons.receipt_long_rounded,
                value: '',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext context) => const LogsPage(),
                  ),
                ),
                trailing: IconButton(
                  tooltip: l10n.settingsClearLogs,
                  icon: const Icon(Icons.delete_sweep_rounded),
                  onPressed: () {
                    log.clear();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.settingsClearLogs)),
                    );
                  },
                ),
              ),
            ],
          ),
          SettingsSection(
            title: l10n.settingsCredits,
            icon: Icons.volunteer_activism_rounded,
            children: <Widget>[
              _TextBlock(text: l10n.settingsCreditsBody),
            ],
          ),
          SettingsSection(
            title: l10n.settingsCopyright,
            icon: Icons.copyright_rounded,
            children: <Widget>[
              _TextBlock(text: l10n.settingsCopyrightBody),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editToken(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextEditingController controller = TextEditingController(
      text: ref.read(settingsProvider).githubToken ?? '',
    );
    final String? value = await showDialog<String>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.settingsToken),
        content: TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          decoration: InputDecoration(hintText: l10n.tokenHint),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null) return;
    await ref.read(settingsProvider.notifier).patch(
      (AppSettings s) => s.copyWith(
        githubToken: value.isEmpty ? null : value,
        clearToken: value.isEmpty,
      ),
    );
  }
}

/// 说明性文字块，用于鸣谢与版权声明。
class _TextBlock extends StatelessWidget {
  const _TextBlock({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          height: 1.55,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
