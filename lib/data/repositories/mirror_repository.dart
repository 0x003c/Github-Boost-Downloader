import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/settings_defaults.dart';
import '../../core/utils/logger.dart';
import '../models/mirror.dart';

/// 镜像列表持久化：首次启动写入内置列表，后续合并新增的内置项。
class MirrorRepository {
  MirrorRepository(this._prefs);

  static const String _key = 'mirrors_v1';

  final SharedPreferences _prefs;
  List<Mirror> _mirrors = const <Mirror>[];

  List<Mirror> get mirrors => List<Mirror>.unmodifiable(_mirrors);

  Future<void> init() async {
    final String? raw = _prefs.getString(_key);
    List<Mirror> loaded = <Mirror>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
        loaded = list
            .whereType<Map<dynamic, dynamic>>()
            .map((Map<dynamic, dynamic> item) => Mirror.fromJson(item.cast()))
            .where((Mirror mirror) => mirror.prefix.isNotEmpty)
            .toList();
      } catch (error) {
        log.warn('镜像列表解析失败，重建内置列表: $error');
      }
    }

    final Set<String> existingPrefixes =
        loaded.map((Mirror m) => m.prefix).toSet();
    final int baseOrder = loaded.length;
    int added = 0;
    final List<Map<String, String>> builtIns = DefaultMirrors.items;
    for (int i = 0; i < builtIns.length; i++) {
      final Map<String, String> item = builtIns[i];
      final String prefix = item['prefix']!;
      if (existingPrefixes.contains(prefix)) continue;
      loaded.add(
        Mirror(
          id: 'builtin_${_slug(item['name']!)}_${i}',
          name: item['name']!,
          prefix: prefix,
          builtIn: true,
          enabled: true,
          order: baseOrder + added,
        ),
      );
      added++;
    }

    _mirrors = _sorted(loaded);
    if (added > 0 || raw == null) {
      await _persist();
    }
  }

  String _slug(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  String newId() {
    final int stamp = DateTime.now().millisecondsSinceEpoch;
    final int random = Random().nextInt(0xFFFF);
    return 'custom_${stamp}_$random';
  }

  List<Mirror> _sorted(List<Mirror> list) {
    final List<Mirror> copy = List<Mirror>.from(list);
    copy.sort((Mirror a, Mirror b) => a.order.compareTo(b.order));
    return copy;
  }

  Future<void> _persist() async {
    await _prefs.setString(
      _key,
      jsonEncode(_mirrors.map((Mirror m) => m.toJson()).toList()),
    );
  }

  Future<void> add(Mirror mirror) async {
    _mirrors = _sorted(<Mirror>[..._mirrors, mirror]);
    await _persist();
  }

  Future<void> update(Mirror mirror) async {
    _mirrors = _mirrors
        .map((Mirror item) => item.id == mirror.id ? mirror : item)
        .toList();
    _mirrors = _sorted(_mirrors);
    await _persist();
  }

  Future<void> remove(String id) async {
    _mirrors = _mirrors.where((Mirror item) => item.id != id).toList();
    await _persist();
  }

  Future<void> setEnabled(String id, bool enabled) async {
    _mirrors = _mirrors
        .map(
          (Mirror item) =>
              item.id == id ? item.copyWith(enabled: enabled) : item,
        )
        .toList();
    await _persist();
  }

  Future<void> reorder(List<Mirror> ordered) async {
    _mirrors = <Mirror>[
      for (int i = 0; i < ordered.length; i++) ordered[i].copyWith(order: i),
    ];
    await _persist();
  }

  Future<void> applyProbeResults(Map<String, Mirror> probeResults) async {
    _mirrors = _mirrors
        .map((Mirror mirror) => probeResults[mirror.id] ?? mirror)
        .toList();
    _mirrors = _sorted(_mirrors);
    await _persist();
  }
}
