import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n_extension/i18n_extension.dart';

import 'blocklist/blocklist_provider.dart';
import 'scanner/scanner_page.dart';
import 'settings/app_theme.dart';

const appName = 'QR Code Buba';

/// To add a language: add it here, and to each `*.i18n.dart` file. The app uses
/// the first one if it does not have the language of the phone.
const appLanguages = {
  'en': 'English',
  'de': 'Deutsch',
  'es': 'Español',
  'fr': 'Français',
  'it': 'Italiano',
  'lv': 'Latviešu',
  'lt': 'Lietuvių',
  'pl': 'Polski',
  'pt-BR': 'Português (Brasil)',
  'pt': 'Português (Portugal)',
  'sk': 'Slovenčina',
  'sv': 'Svenska',
  'uk': 'Українська',
  'zh': '中文（简体）',
  'ja': '日本語',
  'ko': '한국어',
};

class BubaApp extends StatelessWidget {
  const BubaApp({
    super.key,
    this.initialLocale,
    this.home = const ScannerPage(),
  });

  final Locale? initialLocale;
  final Widget home;

  @override
  Widget build(BuildContext context) => I18n(
    initialLocale: initialLocale,
    autoSaveLocale: true,
    supportedLocales: [for (final code in appLanguages.keys) code.asLocale],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    child: _App(home),
  );
}

class _App extends ConsumerStatefulWidget {
  const _App(this.home);

  final Widget home;

  @override
  ConsumerState<_App> createState() => _AppState();
}

class _AppState extends ConsumerState<_App> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _refresh();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  /// Does nothing if the lists are fresh.
  void _refresh() => unawaited(ref.read(blocklistProvider.notifier).refresh());

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: appName,
    debugShowCheckedModeBanner: false,
    theme: ref.watch(appThemeProvider).data,
    locale: I18n.locale,
    supportedLocales: I18n.supportedLocales,
    localizationsDelegates: I18n.localizationsDelegates,
    home: widget.home,
  );
}
