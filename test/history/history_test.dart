import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:qr_code_buba/history/history.dart';

void main() {
  late Directory directory;
  late ProviderContainer container;

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('buba');
    Hive.init(directory.path);
    await Hive.openBox<Map<dynamic, dynamic>>(historyBox);
    container = ProviderContainer();
  });

  tearDown(() async {
    container.dispose();
    await Hive.close();
    directory.deleteSync(recursive: true);
  });

  List<String> texts() =>
      container.read(historyProvider).map((e) => e.text).toList();

  test('keeps the last 100, the newest first', () async {
    final history = container.read(historyProvider.notifier);
    for (var i = 0; i < 105; i++) {
      await history.add('$i');
    }
    expect(texts(), hasLength(100));
    expect(texts().first, '104');
    expect(texts().last, '5');
  });

  test('moves a repeated code to the top', () async {
    final history = container.read(historyProvider.notifier);
    for (final text in ['a', 'b', 'a']) {
      await history.add(text);
    }
    expect(texts(), ['a', 'b']);
  });

  test('removes one, clears all, and survives a restart', () async {
    final history = container.read(historyProvider.notifier);
    for (final text in ['a', 'b', 'c']) {
      await history.add(text);
    }
    await history.remove(container.read(historyProvider)[1]);
    expect(texts(), ['c', 'a']);

    await Hive.close();
    await Hive.openBox<Map<dynamic, dynamic>>(historyBox);
    container.invalidate(historyProvider);
    expect(texts(), ['c', 'a']);

    await container.read(historyProvider.notifier).clear();
    expect(texts(), isEmpty);
  });
}
