import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';

import '../../data/models/app_settings.dart';

/// Material 3 Expressive 与 Miuix（HyperOS）两套主题的构建入口。
class AppTheme {
  AppTheme._();

  static const Curve expressiveCurve = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Duration fastMotion = Duration(milliseconds: 180);
  static const Duration normalMotion = Duration(milliseconds: 320);
  static const List<String> fontFallback = <String>[
    'Noto Sans SC',
    'Microsoft YaHei',
    'PingFang SC',
    'Heiti SC',
    'sans-serif',
  ];

  static ThemeData build({
    required AppSettings settings,
    required Brightness brightness,
    Color? dynamicSeed,
  }) {
    final bool miuix = settings.style == ThemeStyleOption.miuix;
    final Color seed = dynamicSeed ?? settings.seedColor;
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: miuix
          ? DynamicSchemeVariant.fidelity
          : DynamicSchemeVariant.expressive,
    );

    final ColorScheme tuned = miuix
        ? scheme.copyWith(
            surface: brightness == Brightness.light
                ? const Color(0xFFF6F6F8)
                : const Color(0xFF111114),
            surfaceContainerLow: brightness == Brightness.light
                ? Colors.white
                : const Color(0xFF1B1B1F),
            surfaceContainer: brightness == Brightness.light
                ? const Color(0xFFF0F0F3)
                : const Color(0xFF1F1F24),
            outlineVariant: brightness == Brightness.light
                ? const Color(0x14000000)
                : const Color(0x1FFFFFFF),
          )
        : scheme.copyWith(
            surface: brightness == Brightness.light
                ? const Color(0xFFF7F5FB)
                : const Color(0xFF0E0B14),
            surfaceContainerLow: brightness == Brightness.light
                ? Colors.white
                : const Color(0xFF171320),
            surfaceContainer: brightness == Brightness.light
                ? const Color(0xFFF1EDFA)
                : const Color(0xFF1E1929),
          );

    final double radius = miuix ? 16 : 30;
    final BorderRadius cardRadius = BorderRadius.circular(radius);
    final TextTheme textTheme = _textTheme(tuned, miuix: miuix);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: tuned,
      scaffoldBackgroundColor: tuned.surface,
      fontFamily: 'Noto Sans SC',
      fontFamilyFallback: fontFallback,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: tuned.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: cardRadius),
      ),
      dividerTheme: DividerThemeData(
        color: tuned.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: StadiumBorder(
            side: BorderSide(color: tuned.primary.withValues(alpha: 0.12)),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          side: BorderSide(color: tuned.outlineVariant),
          shape: StadiumBorder(),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          shape: const CircleBorder(),
          visualDensity: VisualDensity.compact,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: miuix ? 68 : 78,
        elevation: 0,
        backgroundColor: miuix
            ? tuned.surfaceContainerLow
            : tuned.surfaceContainerLow.withValues(alpha: 0.92),
        surfaceTintColor: Colors.transparent,
        indicatorColor: miuix
            ? tuned.primary.withValues(alpha: 0.10)
            : tuned.primaryContainer,
        indicatorShape: miuix
            ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))
            : const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
          (Set<WidgetState> states) => textTheme.labelSmall?.copyWith(
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: miuix
            ? tuned.surfaceContainer
            : tuned.surfaceContainerHigh.withValues(alpha: 0.55),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: tuned.onSurfaceVariant.withValues(alpha: 0.72),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(miuix ? 14 : 22),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(miuix ? 14 : 22),
          borderSide: BorderSide(
            color: miuix ? tuned.outlineVariant : Colors.transparent,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(miuix ? 14 : 22),
          borderSide: BorderSide(color: tuned.primary, width: 1.6),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        activeTrackColor: tuned.primary,
        inactiveTrackColor: tuned.primary.withValues(alpha: 0.16),
        thumbColor: tuned.primary,
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? tuned.onPrimary
              : tuned.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? tuned.primary
              : tuned.surfaceContainerHigh,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tuned.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: tuned.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tuned.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tuned.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(miuix ? 14 : 18),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: tuned.outlineVariant),
        backgroundColor: tuned.surfaceContainerLow,
        selectedColor: tuned.primaryContainer,
        labelStyle: textTheme.labelMedium,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tuned.primary,
        linearTrackColor: tuned.primary.withValues(alpha: 0.12),
        circularTrackColor: tuned.primary.withValues(alpha: 0.12),
      ),
    );
  }

  static MiuixThemeData miuixThemeData({
    required AppSettings settings,
    required Brightness brightness,
    Color? dynamicSeed,
  }) {
    final Color seed = dynamicSeed ?? settings.seedColor;
    return MiuixThemeData.of(
      brightness,
      lightColors: miuixColorsFromSeed(
        seed: seed,
        dark: false,
        paletteStyle: MiuixThemePaletteStyle.tonalSpot,
      ),
      darkColors: miuixColorsFromSeed(
        seed: seed,
        dark: true,
        paletteStyle: MiuixThemePaletteStyle.tonalSpot,
      ),
    );
  }

  static TextTheme _textTheme(ColorScheme scheme, {required bool miuix}) {
    final Color strong = scheme.onSurface;
    final Color muted = scheme.onSurfaceVariant;
    return TextTheme(
      displaySmall: TextStyle(
        fontSize: 34,
        height: 1.12,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        color: strong,
      ),
      headlineLarge: TextStyle(
        fontSize: 30,
        height: 1.15,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        color: strong,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        height: 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: strong,
      ),
      titleLarge: TextStyle(
        fontSize: miuix ? 18 : 20,
        height: 1.25,
        fontWeight: FontWeight.w600,
        color: strong,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: strong,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: strong,
      ),
      bodyLarge: TextStyle(fontSize: 15, height: 1.5, color: strong),
      bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: muted),
      bodySmall: TextStyle(fontSize: 12.5, height: 1.4, color: muted),
      labelLarge: TextStyle(
        fontSize: 14,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: strong,
      ),
      labelMedium: TextStyle(
        fontSize: 12.5,
        height: 1.2,
        fontWeight: FontWeight.w500,
        color: muted,
      ),
      labelSmall: TextStyle(
        fontSize: 11.5,
        height: 1.2,
        fontWeight: FontWeight.w500,
        color: muted,
      ),
    );
  }

  /// 主页头部的柔和渐变，随主色变化。
  static LinearGradient headerGradient(ColorScheme scheme) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[
        scheme.primary.withValues(alpha: 0.18),
        scheme.tertiary.withValues(alpha: 0.12),
        scheme.surface.withValues(alpha: 0.0),
      ],
    );
  }

  static LinearGradient progressGradient(ColorScheme scheme) {
    return LinearGradient(
      colors: <Color>[scheme.primary, scheme.tertiary],
    );
  }
}
