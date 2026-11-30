import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/settings_defaults.dart';
import '../../data/models/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/providers.dart';
import '../widgets/setting_widgets.dart';

/// 外观设置二级页：风格、配色、深浅色。
class SettingsAppearancePage extends ConsumerWidget {
  const SettingsAppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SettingsNotifier notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsAppearance)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: <Widget>[
          SettingsSection(
            title: l10n.settingsAppearance,
            icon: Icons.palette_rounded,
            children: <Widget>[
              DropdownSettingTile<ThemeStyleOption>(
                label: l10n.settingsStyle,
                icon: Icons.auto_awesome_rounded,
                values: ThemeStyleOption.values,
                labels: <String>[l10n.styleMaterial, l10n.styleMiuix],
                value: settings.style,
                onChanged: (ThemeStyleOption value) =>
                    notifier.patch((AppSettings s) => s.copyWith(style: value)),
              ),
              DropdownSettingTile<String>(
                label: l10n.settingsPalette,
                icon: Icons.color_lens_rounded,
                values: ThemePalettePreset.presets
                    .map((ThemePalettePreset p) => p.id)
                    .toList(),
                labels: ThemePalettePreset.presets
                    .map((ThemePalettePreset p) => paletteLabel(l10n, p.labelKey))
                    .toList(),
                value: settings.paletteId,
                leadingBuilder: (String id) => _PaletteDot(
                  color: ThemePalettePreset.byId(id).seed,
                ),
                onChanged: (String id) => notifier.patch(
                  (AppSettings s) => s.copyWith(
                    paletteId: id,
                    useSystemColor: false,
                    clearCustomSeed: true,
                  ),
                ),
              ),
              SwitchSettingTile(
                label: l10n.settingsPaletteSystem,
                icon: Icons.wallpaper_rounded,
                value: settings.useSystemColor,
                onChanged: (bool value) => notifier.patch(
                  (AppSettings s) => s.copyWith(useSystemColor: value),
                ),
              ),
              DropdownSettingTile<ThemeModeOption>(
                label: l10n.settingsThemeMode,
                icon: Icons.brightness_6_rounded,
                values: ThemeModeOption.values,
                labels: <String>[
                  l10n.themeSystem,
                  l10n.themeLight,
                  l10n.themeDark,
                ],
                value: settings.themeMode,
                onChanged: (ThemeModeOption value) => notifier.patch(
                  (AppSettings s) => s.copyWith(themeMode: value),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 配色下拉项前的圆形色板。
class _PaletteDot extends StatelessWidget {
  const _PaletteDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[color, Color.lerp(color, Colors.white, 0.35)!],
        ),
      ),
    );
  }
}

/// 配色预设的本地化名称。
String paletteLabel(AppLocalizations l10n, String key) {
  switch (key) {
    case 'paletteOcean':
      return l10n.paletteOcean;
    case 'paletteMint':
      return l10n.paletteMint;
    case 'paletteSunset':
      return l10n.paletteSunset;
    case 'paletteRose':
      return l10n.paletteRose;
    case 'paletteForest':
      return l10n.paletteForest;
    default:
      return l10n.paletteIndigo;
  }
}
