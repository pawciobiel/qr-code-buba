import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import 'app_theme.dart' show settingsBox;

/// Whether links to social media can open, after a warning. On at the start.
final openSocialMediaProvider = NotifierProvider<OpenSocialMediaNotifier, bool>(
  OpenSocialMediaNotifier.new,
);

class OpenSocialMediaNotifier extends Notifier<bool> {
  static const _key = 'open_social_media';

  Box<String> get _box => Hive.box(settingsBox);

  @override
  bool build() => _box.get(_key) != 'no';

  Future<void> set({required bool open}) async {
    state = open;
    await _box.put(_key, open ? 'yes' : 'no');
  }
}
