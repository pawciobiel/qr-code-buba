import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../settings/app_theme.dart' show settingsBox;
import '../system_settings.dart';
import 'blocklist_repository.dart';

/// Set in `main`, after the app knows its directory.
final blocklistRepositoryProvider = Provider<BlocklistRepository>(
  (ref) => throw UnimplementedError(),
);

/// The IDs of the lists that the user turned off. A new list starts as on.
final blocklistsOffProvider =
    NotifierProvider<BlocklistsOffNotifier, Set<String>>(
      BlocklistsOffNotifier.new,
    );

class BlocklistsOffNotifier extends Notifier<Set<String>> {
  static const _key = 'blocklists_off';

  Box<String> get _box => Hive.box(settingsBox);

  @override
  Set<String> build() => {
    for (final id in (_box.get(_key) ?? '').split(','))
      if (id.isNotEmpty) id,
  };

  Future<void> set(String id, {required bool on}) async {
    state = on ? state.difference({id}) : {...state, id};
    await _box.put(_key, state.join(','));
    // A list that was off can be missing or old.
    if (on && ref.mounted) {
      await ref.read(blocklistProvider.notifier).refresh();
    }
  }
}

final blocklistProvider = AsyncNotifierProvider<BlocklistNotifier, Blocklists>(
  BlocklistNotifier.new,
);

class BlocklistNotifier extends AsyncNotifier<Blocklists> {
  @override
  Future<Blocklists> build() {
    final off = ref.watch(blocklistsOffProvider);
    return ref.watch(blocklistRepositoryProvider).load(off: off);
  }

  /// Returns the IDs of the lists that are not up to date after this.
  Future<Set<String>> refresh({bool force = false}) async {
    final repository = ref.read(blocklistRepositoryProvider);
    await future;
    final failed = await repository.refresh(
      force: force,
      metered: await isMetered(),
      off: ref.read(blocklistsOffProvider),
    );
    if (!ref.mounted) return failed;
    // Loads the new files, with the settings of this moment.
    ref.invalidateSelf();
    await future;
    return failed;
  }
}
