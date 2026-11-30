import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/settings_defaults.dart';
import '../../data/models/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/providers.dart';
import '../widgets/setting_widgets.dart';
import 'mirrors_page.dart';
import 'proxy_page.dart';
import 'settings_dns_page.dart';

/// 网络与探测设置二级页。
class SettingsNetworkPage extends ConsumerWidget {
  const SettingsNetworkPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);
    final MirrorsState mirrors = ref.watch(mirrorsProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SettingsNotifier notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsNetwork)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: <Widget>[
          SettingsSection(
            title: l10n.settingsNetwork,
            icon: Icons.wifi_tethering_rounded,
            children: <Widget>[
              SliderSettingTile(
                label: l10n.settingsProbeConcurrency,
                description: l10n.settingsProbeConcurrencyHint,
                icon: Icons.hub_rounded,
                value: settings.probeConcurrency.toDouble(),
                min: SettingLimits.probeConcurrencyMin.toDouble(),
                max: SettingLimits.probeConcurrencyMax.toDouble(),
                divisions: SettingLimits.probeConcurrencyMax -
                    SettingLimits.probeConcurrencyMin,
                valueLabel: '${settings.probeConcurrency}',
                onChanged: (double value) => notifier.patch(
                  (AppSettings s) =>
                      s.copyWith(probeConcurrency: value.round()),
                ),
              ),
              SliderSettingTile(
                label: l10n.settingsTimeout,
                description: l10n.settingsTimeoutHint,
                icon: Icons.timer_outlined,
                value: settings.timeoutSeconds.toDouble(),
                min: SettingLimits.timeoutMinSeconds.toDouble(),
                max: SettingLimits.timeoutMaxSeconds.toDouble(),
                divisions: SettingLimits.timeoutMaxSeconds -
                    SettingLimits.timeoutMinSeconds,
                valueLabel: l10n.secondsValue(settings.timeoutSeconds),
                onChanged: (double value) => notifier.patch(
                  (AppSettings s) =>
                      s.copyWith(timeoutSeconds: value.round()),
                ),
              ),
              ValueSettingTile(
                label: l10n.settingsProxy,
                icon: Icons.vpn_lock_rounded,
                value: settings.proxy.enabled
                    ? '${settings.proxy.scheme.toUpperCase()} ${settings.proxy.authority}'
                    : l10n.settingsProxyNone,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext context) => const ProxyPage(),
                  ),
                ),
              ),
              ValueSettingTile(
                label: l10n.settingsMirrors,
                description: l10n.settingsMirrorsHint(mirrors.enabled.length),
                icon: Icons.bolt_rounded,
                value: mirrors.best?.name ?? l10n.mirrorNone,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext context) => const MirrorsPage(),
                  ),
                ),
              ),
              ValueSettingTile(
                label: l10n.settingsDnsOptimize,
                description: l10n.settingsDnsOptimizeDesc,
                icon: Icons.dns_rounded,
                value: settings.browserDnsAcceleration
                    ? l10n.settingsDnsEnabled
                    : l10n.settingsDnsDisabled,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext context) => const SettingsDnsPage(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
