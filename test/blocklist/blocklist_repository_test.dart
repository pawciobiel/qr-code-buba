import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qr_code_buba/blocklist/blocklist_repository.dart';
import 'package:qr_code_buba/blocklist/blocklist_source.dart';

void main() {
  late Directory directory;
  late HttpServer server;
  late BlocklistRepository repository;
  late void Function(HttpRequest) reply;
  var requests = 0;

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('buba');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    requests = 0;
    reply = (r) => r.response
      ..headers.set('etag', '"1"')
      ..write('evil.com\nxn--w-uga1v8h.pl\n<html>\n');
    server.listen((r) {
      requests++;
      reply(r);
      r.response.close();
    });
    repository = BlocklistRepository(
      directory,
      sources: [
        HostListSource(
          id: 'test',
          name: 'Test',
          address: 'http://127.0.0.1:${server.port}/',
        ),
      ],
    );
  });

  tearDown(() async {
    await server.close(force: true);
    directory.deleteSync(recursive: true);
  });

  test('without a list the answer is unknown', () async {
    expect((await repository.load()).contains('example.com'), isNull);
  });

  test('finds a host and its subdomains', () async {
    expect(await repository.refresh(), isEmpty);
    final list = await repository.load();
    expect(list.lists['test']!.length, 2);
    expect(list.contains('evil.com'), isTrue);
    expect(list.contains('evil.com.'), isTrue);
    expect(list.contains('www.login.evil.com'), isTrue);
    expect(list.contains('notevil.com'), isFalse);
    expect(list.contains('evil.com.pl'), isFalse);
    expect(list.contains('com'), isFalse);
  });

  test('an old list still finds a host, but cannot say "absent"', () async {
    await repository.refresh();
    final list = await repository.load();
    final later = DateTime.now().add(const Duration(days: 8));
    expect(list.contains('evil.com', now: later), isTrue);
    expect(list.contains('example.com', now: later), isNull);
  });

  test('does not download a fresh list again', () async {
    await repository.refresh();
    await repository.refresh();
    expect(requests, 1);
  });

  test('sends the ETag and keeps the list after 304', () async {
    await repository.refresh();
    reply = (r) {
      expect(r.headers.value('if-none-match'), '"1"');
      r.response.statusCode = HttpStatus.notModified;
    };
    expect(await repository.refresh(force: true), isEmpty);
    expect(requests, 2);
    expect((await repository.load()).contains('evil.com'), isTrue);
  });

  test('an error or a wrong page does not replace a good list', () async {
    await repository.refresh();
    reply = (r) => r.response.statusCode = 500;
    expect(await repository.refresh(force: true), {'test'});
    reply = (r) => r.response.write('<html>Log in to Wi-Fi</html>');
    expect(await repository.refresh(force: true), {'test'});
    expect((await repository.load()).contains('evil.com'), isTrue);
  });

  group('many lists', () {
    late BlocklistRepository two;

    setUp(() {
      two = BlocklistRepository(
        directory,
        sources: [
          for (final id in ['a', 'b'])
            HostListSource(
              id: id,
              name: id,
              address: 'http://127.0.0.1:${server.port}/$id',
            ),
        ],
      );
      reply = (r) {
        r.response.write('only-${r.uri.path.substring(1)}.com\nboth.com\n');
      };
    });

    test('checks each list and tells which one has the host', () async {
      await two.refresh();
      final lists = await two.load();
      expect(lists.hits('only-a.com'), ['a']);
      expect(lists.hits('www.only-b.com'), ['b']);
      expect(lists.hits('both.com'), ['a', 'b']);
      expect(lists.contains('only-b.com'), isTrue);
      expect(lists.contains('example.com'), isFalse);
    });

    test('does not download or check a list that is off', () async {
      await two.refresh(off: {'b'});
      expect(requests, 1);
      final lists = await two.load(off: {'b'});
      expect(lists.contains('only-a.com'), isTrue);
      expect(lists.contains('only-b.com'), isFalse);
    });

    test('one missing list makes "absent" unknown', () async {
      reply = (r) {
        if (r.uri.path == '/b') {
          r.response.statusCode = 429;
        } else {
          r.response.write('only-a.com\n');
        }
      };
      expect(await two.refresh(), {'b'});
      final lists = await two.load();
      expect(lists.contains('only-a.com'), isTrue);
      expect(lists.contains('example.com'), isNull);
    });

    test('with all lists off the answer is unknown', () async {
      final lists = await two.load(off: {'a', 'b'});
      expect(lists.contains('example.com'), isNull);
    });
  });

  test('ignores a mistake on a list, but not the pages below it', () {
    final source = blocklistSources.last;
    final hosts = source.parse('telegra.ph\nbad.telegra.ph\n');
    expect(hosts, ['bad.telegra.ph']);
  });

  test('each source has its own ID and HTTPS', () {
    expect(
      blocklistSources.map((s) => s.id).toSet(),
      hasLength(blocklistSources.length),
    );
    expect(blocklistSources.every((s) => s.url.isScheme('https')), isTrue);
  });

  test('an old list on the server is not current', () async {
    final old = DateTime.now().subtract(const Duration(days: 8));
    reply = (r) {
      r.response.headers
        ..set('etag', '"1"')
        ..set('last-modified', HttpDate.format(old));
      if (r.headers.value('if-none-match') == '"1"') {
        r.response.statusCode = HttpStatus.notModified;
      } else {
        r.response.write('evil.com\n');
      }
    };
    // The second time the server says "not modified".
    for (var i = 0; i < 2; i++) {
      expect(await repository.refresh(force: true), {'test'});
      final lists = await repository.load();
      expect(lists.contains('evil.com'), isTrue);
      expect(lists.contains('example.com'), isNull);
    }
  });

  test('reads a gzip file', () async {
    reply = (r) => r.response.add(gzip.encode('evil.com\n'.codeUnits));
    final zipped = BlocklistRepository(
      directory,
      sources: [
        HostListSource(
          id: 'zip',
          name: 'Zip',
          address: 'http://127.0.0.1:${server.port}/list.txt.gz',
        ),
      ],
    );
    expect(await zipped.refresh(), isEmpty);
    expect((await zipped.load()).contains('evil.com'), isTrue);
  });

  test('asks less often on mobile data', () async {
    final hourly = BlocklistRepository(
      directory,
      sources: [
        HostListSource(
          id: 'hourly',
          name: 'Hourly',
          address: 'http://127.0.0.1:${server.port}/',
          refreshAfter: const Duration(hours: 1),
        ),
      ],
    );
    await hourly.refresh();
    File('${directory.path}/hourly.txt')
        .setLastModifiedSync(DateTime.now().subtract(const Duration(hours: 2)));
    await hourly.refresh(metered: true);
    expect(requests, 1);
    await hourly.refresh();
    expect(requests, 2);
  });
}
