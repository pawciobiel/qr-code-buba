import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:i18n_extension/i18n_extension.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'blocklist/blocklist_provider.dart';
import 'blocklist/blocklist_repository.dart';
import 'blocklist/phishing_database_license.dart';
import 'history/history.dart';
import 'settings/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(
    () => Stream.value(
      const LicenseEntryWithLineBreaks([
        'Phishing.Database',
      ], phishingDatabaseLicense),
    ),
  );
  final directory = (await getApplicationSupportDirectory()).path;
  Hive.init(directory);
  await Hive.openBox<Map<dynamic, dynamic>>(historyBox);
  await Hive.openBox<String>(settingsBox);
  final locale = await I18n.loadLocale();

  final container = ProviderContainer(
    overrides: [
      blocklistRepositoryProvider.overrideWithValue(
        BlocklistRepository(Directory('$directory/blocklists')),
      ),
    ],
  );
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: BubaApp(initialLocale: locale),
    ),
  );
}
