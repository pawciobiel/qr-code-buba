import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

const historyBox = 'history';
const historyLimit = 100;

@immutable
class HistoryEntry {
  const HistoryEntry(this.text, this.time);

  factory HistoryEntry._fromMap(Map<dynamic, dynamic> map) => HistoryEntry(
    map['text'] as String,
    DateTime.fromMillisecondsSinceEpoch(map['time'] as int),
  );

  final String text;
  final DateTime time;

  Map<String, Object> _toMap() => {
    'text': text,
    'time': time.millisecondsSinceEpoch,
  };
}

final historyProvider = NotifierProvider<HistoryNotifier, List<HistoryEntry>>(
  HistoryNotifier.new,
);

/// The last [historyLimit] codes, the newest first. Each text is there once.
class HistoryNotifier extends Notifier<List<HistoryEntry>> {
  Box<Map<dynamic, dynamic>> get _box => Hive.box(historyBox);

  /// The box has the oldest entry first.
  @override
  List<HistoryEntry> build() =>
      _box.values.map(HistoryEntry._fromMap).toList().reversed.toList();

  Future<void> add(String text, {DateTime? time}) async {
    await _delete(text);
    await _box.add(HistoryEntry(text, time ?? DateTime.now())._toMap());
    if (_box.length > historyLimit) {
      await _box.deleteAll(_box.keys.take(_box.length - historyLimit).toList());
    }
    _reload();
  }

  Future<void> remove(HistoryEntry entry) async {
    // The list must change at once: a Dismissible needs it.
    state = [
      for (final e in state)
        if (e.text != entry.text) e,
    ];
    await _delete(entry.text);
  }

  Future<void> clear() async {
    await _box.clear();
    _reload();
  }

  Future<void> _delete(String text) => _box.deleteAll([
    for (final key in _box.keys)
      if (_box.get(key)?['text'] == text) key,
  ]);

  void _reload() {
    if (ref.mounted) state = build();
  }
}
