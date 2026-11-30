import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/core/storage/json_store.dart';

void main() {
  test('writes and reads map atomically', () async {
    final Directory dir = await Directory.systemTemp.createTemp('gbd_store');
    final File file = File('${dir.path}/data.json');
    final JsonStore store = JsonStore(file);

    expect(await store.readMap(), isNull);

    await store.writeMap(<String, dynamic>{'a': 1, 'b': 'x'});
    final Map<String, dynamic>? loaded = await store.readMap();
    expect(loaded, isNotNull);
    expect(loaded!['a'], 1);
    expect(loaded['b'], 'x');

    await store.writeMap(<String, dynamic>{'a': 2});
    expect((await store.readMap())!['a'], 2);

    await dir.delete(recursive: true);
  });

  test('corrupted file is backed up and treated as empty', () async {
    final Directory dir = await Directory.systemTemp.createTemp('gbd_bad');
    final File file = File('${dir.path}/data.json');
    await file.writeAsString('{not json');
    final JsonStore store = JsonStore(file);

    expect(await store.readMap(), isNull);
    expect(await File('${file.path}.corrupt').exists(), isTrue);

    await dir.delete(recursive: true);
  });
}
