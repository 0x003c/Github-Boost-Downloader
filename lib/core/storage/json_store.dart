import 'dart:convert';
import 'dart:io';

import '../utils/logger.dart';

/// 原子 JSON 文件读写：写临时文件后 rename，避免异常退出损坏数据。
class JsonStore {
  JsonStore(this.file);

  final File file;

  Future<Map<String, dynamic>?> readMap() async {
    final Object? data = await _readJson();
    if (data is Map<String, dynamic>) return data;
    if (data is Map) {
      return data.map(
        (Object? key, Object? value) => MapEntry<String, dynamic>('$key', value),
      );
    }
    return null;
  }

  Future<void> writeMap(Map<String, dynamic> value) async {
    await writeRaw(jsonEncode(value));
  }

  Future<void> writeRaw(String content) async {
    try {
      await file.parent.create(recursive: true);
      final File tmp = File('${file.path}.tmp');
      await tmp.writeAsString(content, flush: true);
      if (await file.exists()) {
        await file.delete();
      }
      await tmp.rename(file.path);
    } catch (error, stack) {
      log.error('JsonStore write failed: $error\n$stack');
    }
  }

  Future<Object?> _readJson() async {
    try {
      if (!await file.exists()) return null;
      final String content = await file.readAsString();
      if (content.trim().isEmpty) return null;
      return jsonDecode(content);
    } catch (error) {
      log.warn('JsonStore read failed, backup and reset: $error');
      try {
        await file.copy('${file.path}.corrupt');
      } catch (_) {
        // 忽略备份失败
      }
      return null;
    }
  }
}
