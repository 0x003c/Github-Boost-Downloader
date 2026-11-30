import 'dart:collection';

import 'package:flutter/foundation.dart';

enum LogLevel { debug, info, warn, error }

class LogEntry {
  LogEntry(this.level, this.message, {DateTime? time})
    : time = time ?? DateTime.now();

  final LogLevel level;
  final String message;
  final DateTime time;

  String get label {
    switch (level) {
      case LogLevel.debug:
        return 'D';
      case LogLevel.info:
        return 'I';
      case LogLevel.warn:
        return 'W';
      case LogLevel.error:
        return 'E';
    }
  }
}

/// 轻量日志：环形缓冲 + 脱敏，供设置页“诊断日志”查看。
class AppLogger {
  AppLogger._();

  static final AppLogger instance = AppLogger._();

  static const int _capacity = 300;
  final ListQueue<LogEntry> _entries = ListQueue<LogEntry>();
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  List<LogEntry> get entries => _entries.toList(growable: false);

  void log(LogLevel level, String message) {
    final String sanitized = _sanitize(message);
    _entries.addLast(LogEntry(level, sanitized));
    while (_entries.length > _capacity) {
      _entries.removeFirst();
    }
    revision.value++;
    if (kDebugMode) {
      debugPrint('[${level.name.toUpperCase()}] $sanitized');
    }
  }

  void debug(String message) => log(LogLevel.debug, message);
  void info(String message) => log(LogLevel.info, message);
  void warn(String message) => log(LogLevel.warn, message);
  void error(String message) => log(LogLevel.error, message);

  void clear() {
    _entries.clear();
    revision.value++;
  }

  String dump() {
    final StringBuffer buffer = StringBuffer();
    for (final LogEntry entry in _entries) {
      buffer.writeln(
        '${entry.time.toIso8601String()} [${entry.label}] ${entry.message}',
      );
    }
    return buffer.toString();
  }

  /// 避免把 token、代理密码写进日志。
  String _sanitize(String message) {
    String result = message;
    result = result.replaceAllMapped(
      RegExp(r'(Authorization:\s*)(\S+)', caseSensitive: false),
      (Match m) => '${m.group(1)}***',
    );
    result = result.replaceAllMapped(
      RegExp(r'(access_token=)([^&\s]+)'),
      (Match m) => '${m.group(1)}***',
    );
    result = result.replaceAllMapped(
      RegExp(r'(Proxy-Authorization:\s*)(\S+)', caseSensitive: false),
      (Match m) => '${m.group(1)}***',
    );
    return result;
  }
}

final AppLogger log = AppLogger.instance;
