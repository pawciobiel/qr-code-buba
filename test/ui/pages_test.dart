import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:i18n_extension/i18n_extension.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_code_buba/app.dart';
import 'package:qr_code_buba/blocklist/blocklist_provider.dart';
import 'package:qr_code_buba/blocklist/blocklist_repository.dart';
import 'package:qr_code_buba/history/history.dart';
import 'package:qr_code_buba/history/history_page.dart';
import 'package:qr_code_buba/link_safety/link_report.dart';
import 'package:qr_code_buba/result/result_page.dart';
import 'package:qr_code_buba/result/result_page.i18n.dart';
import 'package:qr_code_buba/scanner/code_chooser.dart';
import 'package:qr_code_buba/scanner/scan_button.dart';
import 'package:qr_code_buba/settings/about_page.dart';
import 'package:qr_code_buba/settings/app_theme.dart';
import 'package:qr_code_buba/settings/settings_page.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _FakeBlocklist extends BlocklistNotifier {
  @override
  Future<Blocklists> build() async => Blocklists({
    'cert_pl': HostList(const {'evil.com'}, updatedAt: DateTime.now()),
  });

  static Set<String> failed = {};

  @override
  Future<Set<String>> refresh({bool force = false}) async => failed;
}

void main() {
  late List<String> copied;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // Boxes in memory: file access never ends in the fake time of a test.
    await Hive.openBox<Map<dynamic, dynamic>>(historyBox, bytes: Uint8List(0));
    await Hive.openBox<String>(settingsBox, bytes: Uint8List(0));
    copied = [];
    Translations.missingKeys.clear();
    Translations.missingTranslations.clear();
  });

  tearDown(() async {
    await Hive.close();
    expect(Translations.missingKeys, isEmpty);
    expect(Translations.missingTranslations, isEmpty);
  });

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    String locale = 'pl',
  }) async {
    // A small phone with large text: nothing must overflow.
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [blocklistProvider.overrideWith(_FakeBlocklist.new)],
        child: BubaApp(initialLocale: locale.asLocale, home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a safe link shows the host and "Open"', (tester) async {
    await show(tester, const ResultPage('https://example.com/a?id=77'));
    expect(find.text('Nie wykryto zagrożeń'), findsOneWidget);
    expect(find.text('example.com'), findsOneWidget);
    expect(find.text('Otwórz'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Pełny adres'), 100);
    expect(find.text('77'), findsOneWidget);

    await tester.tap(find.text('Kopiuj'));
    await tester.pump();
    expect(copied, ['https://example.com/a?id=77']);
  });

  testWidgets('a listed site has no "Open"', (tester) async {
    await show(tester, const ResultPage('https://login.evil.com/'));
    expect(find.text('Niebezpieczne! Nie otwieraj'), findsOneWidget);
    // The warning names the list.
    await tester.scrollUntilVisible(find.textContaining('CERT Polska'), 100);
    expect(find.text('Otwórz'), findsNothing);
    expect(find.text('Kopiuj'), findsOneWidget);
  });

  testWidgets('a suspicious link asks again', (tester) async {
    await show(tester, const ResultPage('http://example.com/'));
    expect(find.text('Uważaj'), findsOneWidget);
    await tester.tap(find.text('Otwórz'));
    await tester.pumpAndSettle();
    expect(find.text('Tak, otwórz'), findsOneWidget);
    await tester.tap(find.text('Nie, wróć'));
    await tester.pumpAndSettle();
    expect(find.text('Tak, otwórz'), findsNothing);
  });

  for (final text in [
    'javascript:alert(1)',
    r'https://evil.com\@example.com',
  ]) {
    testWidgets('refuses $text', (tester) async {
      await show(tester, ResultPage(text));
      expect(find.textContaining('Buba go nie otworzy'), findsOneWidget);
      expect(find.text('Otwórz'), findsNothing);
    });
  }

  testWidgets('Wi-Fi copies the password', (tester) async {
    await show(tester, const ResultPage('WIFI:S:Dom;T:WPA;P:tajne;;'));
    await tester.tap(find.text('Kopiuj hasło'));
    expect(copied, ['tajne']);
  });

  for (final text in [
    'WIFI:S:Cafe;T:nopass;;', 'tel:123', 'smsto:123:hej', 'Witaj', //
    'mailto:a@b.pl?subject=x&body=y',
  ]) {
    testWidgets('shows $text without "Open"', (tester) async {
      await show(tester, ResultPage(text));
      expect(find.text('Otwórz'), findsNothing);
    });
  }

  testWidgets('every warning has a Polish text', (tester) async {
    await show(tester, const SizedBox());
    final texts = LinkWarning.values.map(warningText).toSet();
    expect(texts, hasLength(LinkWarning.values.length));
  });

  testWidgets('history hides the Wi-Fi password and deletes', (tester) async {
    await tester.runAsync(() async {
      final box = Hive.box<Map<dynamic, dynamic>>(historyBox);
      await box.add({'text': 'WIFI:S:Dom;T:WPA;P:tajne;;', 'time': 0});
      await box.add({'text': 'https://example.com/x', 'time': 1});
    });
    await show(tester, const HistoryPage());
    expect(find.text('Dom'), findsOneWidget);
    expect(find.text('example.com'), findsOneWidget);
    expect(find.textContaining('tajne'), findsNothing);

    await tester.runAsync(
      () => tester.tap(find.byIcon(Icons.close_rounded).first),
    );
    await tester.pumpAndSettle();
    expect(find.text('example.com'), findsNothing);

    await tester.tap(find.byIcon(Icons.delete_sweep_rounded));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Usuń'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.text('Nie ma jeszcze kodów'), findsOneWidget);
  });

  testWidgets('settings change the theme and the language', (tester) async {
    await show(tester, const SettingsPage());
    await tester.runAsync(() => tester.tap(find.text('Różowy')));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(SettingsPage));
    expect(Theme.of(context).colorScheme.primary, AppTheme.pink.seed);

    final language = find.byIcon(Icons.language_rounded);
    await tester.scrollUntilVisible(language, 100);
    await tester.ensureVisible(language);
    await tester.pumpAndSettle();
    await tester.tap(language);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Licences'), 100);
  });

  testWidgets('settings turn a list off and on', (tester) async {
    await show(tester, const SettingsPage());
    final tile = find.widgetWithText(CheckboxListTile, 'Phishing.Database');
    await tester.scrollUntilVisible(tile, 100);
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(tile).value, isTrue);

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(tile).value, isFalse);
    expect(find.text('Wyłączona'), findsOneWidget);
    expect(
      Hive.box<String>(settingsBox).get('blocklists_off'),
      'phishing_database',
    );

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(tile).value, isTrue);
  });

  testWidgets('a social media link asks first', (tester) async {
    await show(tester, const ResultPage('https://www.instagram.com/ola'));
    expect(find.text('Uważaj'), findsOneWidget);
    await tester.tap(find.text('Otwórz'));
    await tester.pumpAndSettle();
    expect(find.text('Tak, otwórz'), findsOneWidget);
  });

  testWidgets('social media off in the settings: no "Open"', (tester) async {
    await show(tester, const SettingsPage());
    final tile = find.widgetWithText(
      CheckboxListTile,
      'Pozwól otwierać portale społecznościowe i filmy',
    );
    await tester.scrollUntilVisible(tile, 100);
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(tile).value, isTrue);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(tile).value, isFalse);

    await tester.pumpWidget(const SizedBox());
    await show(tester, const ResultPage('https://www.instagram.com/ola'));
    expect(find.text('Otwórz'), findsNothing);
    expect(find.textContaining('wyłączone w ustawieniach'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await show(tester, const ResultPage('https://example.com/'));
    expect(find.text('Otwórz'), findsOneWidget);
  });

  testWidgets('several codes: the user chooses one', (tester) async {
    String? chosen;
    await show(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => chosen = await chooseCode(context, const [
            'https://example.com/a',
            'https://example.com/b',
            'WIFI:S:Szkola;T:WPA;P:tajne;;',
          ]),
          child: const Text('go'),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('example.com'), findsNWidgets(2));
    expect(find.text('Szkola'), findsOneWidget);
    expect(find.textContaining('tajne'), findsNothing);

    await tester.tap(find.text('https://example.com/b'));
    await tester.pumpAndSettle();
    expect(chosen, 'https://example.com/b');
  });

  testWidgets('the scan button is round and large', (tester) async {
    var pressed = 0;
    await show(tester, Center(child: ScanButton(onPressed: () => pressed++)));
    expect(tester.getSize(find.byType(ScanButton)), const Size(116, 116));
    await tester.tap(find.text('Skanuj'));
    expect(pressed, 1);
  });

  testWidgets('a failed update names the list', (tester) async {
    addTearDown(() => _FakeBlocklist.failed = {});
    await show(tester, const SettingsPage());
    final button = find.text('Aktualizuj teraz');
    await tester.scrollUntilVisible(button, 100);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();

    _FakeBlocklist.failed = {'phishing_database'};
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Nie udało się pobrać: Phishing.Database. Pozostałe listy są aktualne.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('settings open "About" with the link to the code', (
    tester,
  ) async {
    await show(tester, const SettingsPage());
    final button = find.text('O aplikacji');
    await tester.scrollUntilVisible(button, 100);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Wersja $appVersion'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('github.com/pawciobiel/qr-code-buba'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Kod źródłowy na GitHubie'), findsOneWidget);
  });

  test('"About" has the version of the app', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: $appVersion+'),
    );
  });

  testWidgets('the navigation bar does not cover the last button', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(bottom: 48);
    await show(tester, const SettingsPage());
    await tester.scrollUntilVisible(find.text('Licencje'), 100);
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(OutlinedButton, 'Licencje');
    expect(tester.getBottomLeft(button).dy, lessThanOrEqualTo(640 - 48));
  });

  // The set-up fails a test with a missing text or a text that is too wide.
  for (final code in appLanguages.keys) {
    testWidgets('all pages work in $code', (tester) async {
      Future<void> scrollThrough(Widget page) async {
        await tester.pumpWidget(const SizedBox());
        await show(tester, page, locale: code);
        expect(I18n.locale.toLanguageTag(), code);
        for (var i = 0; i < 12; i++) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -300),
          );
          await tester.pumpAndSettle();
        }
      }

      for (final page in const [
        SettingsPage(),
        AboutPage(),
        ResultPage('https://login.evil.com/?password=a'),
        ResultPage('http://bit.ly:81/a.apk?token=1&u=https://example.com'),
        ResultPage('https://www.instagram.com/a'),
        ResultPage('WIFI:S:Szkola;T:nopass;;'),
        ResultPage('javascript:alert(1)'),
      ]) {
        await scrollThrough(page);
      }
      await tester.pumpWidget(const SizedBox());
      await show(tester, const HistoryPage(), locale: code);
    });
  }

  testWidgets('each language has all warnings', (tester) async {
    for (final code in appLanguages.keys) {
      await tester.pumpWidget(const SizedBox());
      await show(tester, const SizedBox(), locale: code);
      final texts = LinkWarning.values.map(warningText).toSet();
      expect(texts, hasLength(LinkWarning.values.length), reason: code);
    }
  });

  test('each language has a page in the stores', () {
    final folders = [
      for (final folder in Directory('fastlane/metadata/android').listSync())
        folder.uri.pathSegments.lastWhere((part) => part.isNotEmpty),
    ];
    for (final code in appLanguages.keys) {
      final store = code == 'pt' ? 'pt-PT' : code;
      expect(
        folders.where((f) => f == store || f.startsWith('$store-')),
        hasLength(1),
        reason: code,
      );
    }
    for (final folder in folders) {
      String read(String name) =>
          File('fastlane/metadata/android/$folder/$name')
              .readAsStringSync()
              .trim();
      // The limits of Google Play.
      expect(read('title.txt').length, lessThanOrEqualTo(30));
      expect(read('short_description.txt').length, lessThanOrEqualTo(80));
      expect(read('full_description.txt').length, lessThanOrEqualTo(4000));
    }
  });

  testWidgets('the last language is above the navigation bar', (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 48);
    await show(tester, const SettingsPage());
    Future<void> open() async {
      final tile = find.byIcon(Icons.expand_more_rounded);
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
    }

    await tester.scrollUntilVisible(
      find.byIcon(Icons.expand_more_rounded),
      100,
    );
    await open();
    final last = find.text(appLanguages.values.last);
    await tester.ensureVisible(last);
    await tester.drag(last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(last).dy, lessThan(640 - 48));
    await tester.tap(last);
    await tester.pumpAndSettle();
    expect(find.text('설정'), findsOneWidget);

    // The list opens at the language in use.
    await open();
    expect(last.hitTestable(), findsWidgets);
  });
}
