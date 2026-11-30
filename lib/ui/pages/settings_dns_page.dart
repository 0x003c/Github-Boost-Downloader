import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../services/browser_dns_accelerator.dart';
import '../../state/browser_dns_provider.dart';
import '../../state/providers.dart';
import '../widgets/setting_widgets.dart';

/// DNS 优选设置：DoH 服务、GitHub IP 探测与本机代理状态。
class SettingsDnsPage extends ConsumerStatefulWidget {
  const SettingsDnsPage({super.key});

  @override
  ConsumerState<SettingsDnsPage> createState() => _SettingsDnsPageState();
}

class _SettingsDnsPageState extends ConsumerState<SettingsDnsPage> {
  late final TextEditingController _customDoh;

  @override
  void initState() {
    super.initState();
    _customDoh = TextEditingController(
      text: ref.read(settingsProvider).customDohUrl ?? '',
    );
  }

  @override
  void dispose() {
    _customDoh.dispose();
    super.dispose();
  }

  Future<void> _saveCustomUrl() async {
    final String value = _customDoh.text.trim();
    await ref.read(settingsProvider.notifier).patch(
      (AppSettings settings) => settings.copyWith(customDohUrl: value),
    );
    if (!mounted) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.settingsDnsSaved)));
    await ref.read(browserDnsAcceleratorProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = ref.watch(settingsProvider);
    final DnsAccelerationState dns = ref.watch(browserDnsAcceleratorProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final SettingsNotifier settingsNotifier = ref.read(
      settingsProvider.notifier,
    );
    final BrowserDnsAccelerator accelerator = ref.read(
      browserDnsAcceleratorProvider.notifier,
    );
    final List<DnsHostEntry> entries = dns.hosts.values.toList()
      ..sort((DnsHostEntry a, DnsHostEntry b) => a.host.compareTo(b.host));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsDnsOptimize)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: <Widget>[
          SettingsSection(
            title: l10n.settingsDnsOptimize,
            icon: Icons.dns_rounded,
            children: <Widget>[
              SwitchSettingTile(
                label: l10n.settingsDnsEnable,
                description: l10n.settingsDnsEnableDesc,
                icon: Icons.bolt_rounded,
                value: settings.browserDnsAcceleration,
                onChanged: (bool value) async {
                  await settingsNotifier.patch(
                    (AppSettings s) =>
                        s.copyWith(browserDnsAcceleration: value),
                  );
                  await accelerator.applySettings();
                },
              ),
              DropdownSettingTile<DohProviderOption>(
                label: l10n.settingsDnsProvider,
                icon: Icons.public_rounded,
                values: DohProviderOption.values,
                labels: <String>[
                  l10n.settingsDnsProviderCloudflare,
                  l10n.settingsDnsProviderGoogle,
                  l10n.settingsDnsProviderAliyun,
                  l10n.settingsDnsProviderCustom,
                ],
                value: settings.dohProvider,
                onChanged: (DohProviderOption value) async {
                  await settingsNotifier.patch(
                    (AppSettings s) => s.copyWith(dohProvider: value),
                  );
                  if (settings.browserDnsAcceleration) {
                    await accelerator.refresh();
                  }
                },
              ),
              if (settings.dohProvider == DohProviderOption.custom)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      TextField(
                        controller: _customDoh,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _saveCustomUrl(),
                        decoration: InputDecoration(
                          labelText: l10n.settingsDnsCustomUrl,
                          hintText: 'https://dns.example.com/resolve',
                          helperText: l10n.settingsDnsCustomUrlHint,
                          helperMaxLines: 3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.tonalIcon(
                          onPressed: _saveCustomUrl,
                          icon: const Icon(Icons.save_rounded, size: 18),
                          label: Text(l10n.save),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SettingsSection(
            title: l10n.settingsDnsResult,
            icon: Icons.speed_rounded,
            trailing: dns.busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
            children: <Widget>[
              ValueSettingTile(
                label: l10n.settingsDnsProxyStatus,
                icon: Icons.lan_rounded,
                value: dns.running && dns.port != null
                    ? l10n.settingsDnsProxyRunning(dns.port!)
                    : l10n.settingsDnsProxyOff,
              ),
              ValueSettingTile(
                label: l10n.settingsDnsLastProbe,
                icon: Icons.schedule_rounded,
                value: dns.updatedAt == null
                    ? l10n.settingsDnsNever
                    : TimeOfDay.fromDateTime(dns.updatedAt!).format(context),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                child: FilledButton.icon(
                  onPressed: dns.busy || !settings.browserDnsAcceleration
                      ? null
                      : () => accelerator.refresh(),
                  icon: const Icon(Icons.travel_explore_rounded),
                  label: Text(
                    dns.busy ? l10n.settingsDnsProbing : l10n.settingsDnsProbe,
                  ),
                ),
              ),
            ],
          ),
          if (!settings.browserDnsAcceleration)
            _Notice(
              icon: Icons.info_outline_rounded,
              message: l10n.settingsDnsDisabledHint,
            )
          else if (!dns.supported)
            _Notice(
              icon: Icons.error_outline_rounded,
              message: l10n.settingsDnsUnsupported,
              error: true,
            ),
          if (settings.browserDnsAcceleration && dns.error != null)
            _Notice(
              icon: Icons.error_outline_rounded,
              message: dns.error!,
              error: true,
            ),
          if (entries.isNotEmpty)
            SettingsSection(
              title: l10n.settingsDnsHosts,
              icon: Icons.language_rounded,
              children: <Widget>[
                for (final DnsHostEntry entry in entries)
                  ValueSettingTile(
                    label: entry.host,
                    description: l10n.settingsDnsCandidates(entry.ips.length),
                    value: entry.bestIp == null
                        ? l10n.settingsDnsNoIp
                        : '${entry.best?.ip} · ${entry.best?.latencyMs} ms',
                    valueColor: entry.bestIp == null
                        ? theme.colorScheme.error
                        : null,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.message,
    this.error = false,
  });

  final IconData icon;
  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = error
        ? theme.colorScheme.error
        : theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
