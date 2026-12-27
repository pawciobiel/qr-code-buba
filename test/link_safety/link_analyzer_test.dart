import 'package:flutter_test/flutter_test.dart';
import 'package:qr_code_buba/link_safety/link_analyzer.dart';
import 'package:qr_code_buba/link_safety/link_report.dart';

LinkReport? analyze(String link, {bool? blocked = false}) =>
    analyzeLink(link, isBlocked: (_) => blocked);

void expectWarnings(String link, Set<LinkWarning> warnings) {
  final report = analyze(link);
  expect(report, isNotNull, reason: link);
  expect(report!.warnings.toSet(), warnings, reason: link);
}

void main() {
  group('safe links', () {
    for (final link in [
      'https://example.com',
      'https://example.com/',
      'https://example.com:443/path',
      'HTTPS://EXAMPLE.COM/MENU',
      'https://www.example.com/a/b.html?id=5&lang=pl#top',
      'https://sklep.example.pl/p?utm_source=qr&utm_campaign=summer-sale-2026-poland-warsaw-centre',
      'https://example.com/?q=dwa+słowa',
      'https://example.com./',
    ]) {
      test(link, () {
        expectWarnings(link, {});
        expect(analyze(link)!.level, RiskLevel.ok);
      });
    }
  });

  group('refuses', () {
    for (final link in [
      '',
      'example.com',
      'javascript:alert(1)',
      'file:///etc/passwd',
      'intent://scan/#Intent;scheme=zxing;end',
      'ftp://example.com/',
      'https:example.com',
      'https:/example.com',
      'https://',
      'https:///example.com',
      'https://?a=b',
      'https://@/',
      // A browser reads `\` as `/` and opens evil.com.
      r'https://evil.com\@example.com/',
      r'https://evil.com\.example.com/',
      // A browser removes these characters.
      'https://exam\tple.com/',
      'https://example.com/\nhttps://evil.com/',
      'https://example.com/a b',
      'https://exa\u200Bmple.com/',
      'https://example\u202Emoc.live/',
      // A browser changes these characters to ASCII.
      'https://example。com/',
      'https://ｅxample.com/',
      // Dart and browsers read a second `@` differently.
      'https://a@b@example.com/',
      'https://exa%6Dple.com/',
      'https://example..com/',
      'https://.example.com/',
      'https://example.com:port/',
      'https://example.com:99999/',
      'https://example.com:0/',
      'https://[::1/',
      'https://exa mple.com',
      'https://exa<b>mple.com',
    ]) {
      test(link.replaceAll('\n', r'\n'), () => expect(analyze(link), isNull));
    }
  });

  group('warns about', () {
    final cases = <LinkWarning, List<String>>{
      LinkWarning.notEncrypted: ['http://example.com/', 'HTTP://example.com'],
      LinkWarning.misleadingUserInfo: [
        'https://mbank.pl@example.com/',
        'https://mbank.pl:443@example.com/',
        // `／` is not a slash, so the site is after `@`.
        'https://mbank.pl／@example.com/',
      ],
      LinkWarning.numericAddress: [
        'https://192.168.0.1/',
        'https://2130706433/',
        'https://0x7f.1/',
        'https://[::1]/',
        'https://[2001:db8::1]/x',
        'https://localhost/',
        'https://router.lan/',
      ],
      LinkWarning.unusualPort: [
        'https://example.com:8443/',
        'https://example.com:80/',
      ],
      LinkWarning.shortener: [
        'https://bit.ly/3abc',
        'https://www.tinyurl.com/x',
      ],
      LinkWarning.programFile: [
        'https://example.com/app.apk',
        'https://example.com/APP.APK?v=1',
        'https://example.com/get?file=setup.exe',
        'https://example.com/app%2Eapk',
      ],
      LinkWarning.nestedLink: [
        'https://example.com/?next=https://evil.com/',
        'https://example.com/?next=https%3A%2F%2Fevil.com',
        'https://example.com/?next=https%253A%252F%252Fevil.com',
        'https://example.com/?next=//evil.com',
        'https://example.com/r/https://evil.com',
        'https://example.com/#next=https://evil.com',
        // Base64 of https://evil.com
        'https://example.com/?u=aHR0cHM6Ly9ldmlsLmNvbQ==',
        'https://example.com/?u=aHR0cHM6Ly9ldmlsLmNvbQ',
      ],
      LinkWarning.sensitiveParameter: [
        'https://example.com/?token=abc',
        'https://example.com/?Access_Token=abc',
        'https://example.com/#access_token=abc',
        'https://example.com/?api-key=abc',
        'https://example.com/?user[password]=abc&PIN=1234',
      ],
      LinkWarning.hiddenCharacters: [
        'https://example.com/?a=x%E2%80%AEy',
        'https://example.com/?a%E2%80%8B=x',
        'https://example.com/pa%00th',
      ],
    };
    cases.forEach((warning, links) {
      for (final link in links) {
        test('${warning.name}: $link', () {
          expectWarnings(link, {warning});
          expect(analyze(link)!.level, RiskLevel.caution);
          expect(analyze(link)!.canOpen, isTrue);
        });
      }
    });

    test('long encoded data', () {
      const base64 =
          'VGhpcyBpcyBhIGxvbmcgdGV4dCB3aXRoIDEyMyBudW1iZXJzIGluc2lkZQ==';
      for (final value in [
        base64,
        base64.replaceAll('=', '%3D'),
        'a1' * 32,
        'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.dozjgNryP4J3jVmNHl0w5N_XgL0n3I9P',
      ]) {
        expectWarnings('https://example.com/?d=$value', {
          LinkWarning.encodedData,
        });
      }
    });

    test('letters outside a-z', () {
      expectWarnings('https://żółw.pl/', {LinkWarning.specialLetters});
      expectWarnings('https://xn--w-uga1v8h.pl/', {LinkWarning.specialLetters});
    });

    test('a Cyrillic letter in a Latin name', () {
      const warnings = {LinkWarning.mixedAlphabets, LinkWarning.specialLetters};
      // The first "а" is Cyrillic.
      expectWarnings('https://аllegro.pl/', warnings);
      expectWarnings(
        'https://${analyze('https://аllegro.pl')!.asciiHost}/',
        warnings,
      );
    });

    test('many problems, the most important first', () {
      final report = analyze('http://bank.pl@10.0.0.1:8080/a.apk?pin=1');
      expect(report!.warnings, [
        LinkWarning.notEncrypted,
        LinkWarning.misleadingUserInfo,
        LinkWarning.numericAddress,
        LinkWarning.unusualPort,
        LinkWarning.programFile,
        LinkWarning.sensitiveParameter,
      ]);
    });
  });

  group('blocklist', () {
    test('a hit is a danger and stops the opening', () {
      final report = analyze('https://example.com/', blocked: true)!;
      expect(report.level, RiskLevel.danger);
      expect(report.canOpen, isFalse);
    });

    test('no list is a caution, not a safe link', () {
      final report = analyze('https://example.com/', blocked: null)!;
      expect(report.warnings, [LinkWarning.blocklistUnavailable]);
      expect(report.level, RiskLevel.caution);
    });

    test('gets the ASCII host in lower case', () {
      final hosts = <String>[];
      bool? lookup(String host) {
        hosts.add(host);
        return false;
      }

      analyzeLink('https://user@ŻÓŁW.PL:99/x', isBlocked: lookup);
      analyzeLink('https://Example.COM/', isBlocked: lookup);
      expect(hosts, ['xn--w-uga1v8h.pl', 'example.com']);
    });
  });

  group('shows', () {
    test('the site after @, not the text before it', () {
      final report = analyze('https://mbank.pl@evil.com/login')!;
      expect(report.host, 'evil.com');
      expect(report.uri.host, 'evil.com');
    });

    test('the readable host and opens the ASCII one', () {
      final report = analyze('https://xn--w-uga1v8h.pl/')!;
      expect(report.host, 'żółw.pl');
      expect(report.uri.toString(), 'https://xn--w-uga1v8h.pl/');
    });

    test('decoded parameters in their order, with duplicates', () {
      final report = analyze(
        'https://example.com/?b=1&a=dwa+s%C5%82owa&b=2&empty=&flag&bad=%zz#part',
      )!;
      expect(report.parameters, const [
        LinkParameter('b', '1'),
        LinkParameter('a', 'dwa słowa'),
        LinkParameter('b', '2'),
        LinkParameter('empty', ''),
        LinkParameter('flag', ''),
        LinkParameter('bad', '%zz'),
        LinkParameter('#', 'part'),
      ]);
    });

    test('hidden characters as codes', () {
      expect(revealHidden('a\u202Eb\u200Bc'), 'a[U+202E]b[U+200B]c');
    });
  });

  group('social media', () {
    for (final link in [
      'https://www.instagram.com/ola.kowalska',
      'https://instagram.com./ola',
      'https://m.facebook.com/profile.php?id=1',
      'https://fb.me/ola',
      'https://www.tiktok.com/@ola',
      'https://x.com/ola',
      'https://t.me/ola',
      'https://www.youtube.com/@ola',
      'https://youtu.be/abc',
      'https://vimeo.com/123',
      'https://www.twitch.tv/ola',
    ]) {
      test('$link opens after a warning', () {
        expectWarnings(link, {LinkWarning.socialMedia});
        expect(analyze(link)!.level, RiskLevel.caution);
        expect(analyze(link)!.canOpen, isTrue);
      });

      test('$link does not open if it is off', () {
        final report = analyzeLink(
          link,
          isBlocked: (_) => false,
          openSocialMedia: false,
        )!;
        expect(report.isOffInSettings, isTrue);
        expect(report.canOpen, isFalse);
      });
    }

    test('similar names are not social media', () {
      for (final link in [
        'https://netflix.com/',
        'https://myinstagram.com/',
        'https://instagram.com.example.org/',
        'https://example.com/instagram.com',
      ]) {
        expectWarnings(link, {});
        final report = analyzeLink(
          link,
          isBlocked: (_) => false,
          openSocialMedia: false,
        )!;
        expect(report.canOpen, isTrue, reason: link);
      }
    });

    test('a listed site stays a danger', () {
      final report = analyze('https://instagram.com/x', blocked: true)!;
      expect(report.level, RiskLevel.danger);
      expect(report.canOpen, isFalse);
    });
  });
}
