import 'package:intl/intl.dart';

import '../constants/settings_defaults.dart';

class Formatters {
  Formatters._();

  static String bytes(int value, {String? locale}) {
    if (value <= 0) return '0 B';
    const List<String> units = <String>['B', 'KB', 'MB', 'GB', 'TB'];
    double size = value.toDouble();
    int index = 0;
    while (size >= 1024 && index < units.length - 1) {
      size /= 1024;
      index++;
    }
    final NumberFormat format = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: index == 0 ? 0 : (size < 10 ? 2 : 1),
    );
    return '${format.format(size)} ${units[index]}';
  }

  static String speed(int bytesPerSecond, {String? locale}) {
    if (bytesPerSecond <= 0) return '—';
    return '${bytes(bytesPerSecond, locale: locale)}/s';
  }

  static String percent(double ratio, {int decimals = 0}) {
    if (ratio.isNaN || ratio.isInfinite) return '0%';
    return '${(ratio.clamp(0, 1) * 100).toStringAsFixed(decimals)}%';
  }

  static String duration(Duration duration) {
    if (duration.inSeconds <= 0) return '—';
    final int hours = duration.inHours;
    final int minutes = duration.inMinutes.remainder(60);
    final int seconds = duration.inSeconds.remainder(60);
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    }
    return '${seconds}s';
  }

  static String eta(int remainingBytes, int bytesPerSecond) {
    if (bytesPerSecond <= 0 || remainingBytes <= 0) return '—';
    return duration(Duration(seconds: remainingBytes ~/ bytesPerSecond));
  }

  static String dateTime(DateTime time, {String? locale}) {
    final String pattern = (locale ?? 'en').startsWith('zh')
        ? 'yyyy-MM-dd HH:mm'
        : 'yyyy-MM-dd HH:mm';
    return DateFormat(pattern, locale).format(time);
  }

  static String shortDate(DateTime time, {String? locale}) {
    return DateFormat('MM-dd HH:mm', locale).format(time);
  }

  /// 速度限制的展示：0 表示不限速。
  static String speedLimit(int kbps, {String? locale, required String unlimited}) {
    if (kbps <= 0) return unlimited;
    if (kbps >= 1024) {
      return '${(kbps / 1024).toStringAsFixed(1)} MB/s';
    }
    return '$kbps KB/s';
  }

  static String probeLatency(int? latencyMs, {required String unavailable}) {
    if (latencyMs == null) return unavailable;
    return '$latencyMs ms';
  }

  static String segmentRange(int start, int end, {String? locale}) {
    return '${bytes(start, locale: locale)} - ${bytes(end, locale: locale)}';
  }

  static int clampSetting(int value, int min, int max) =>
      SettingLimits.clampInt(value, min, max);
}
