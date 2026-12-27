import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'blocklist_source.dart';

/// One list on the phone.
@immutable
class HostList {
  const HostList(this._hosts, {required this.updatedAt});

  const HostList.missing() : _hosts = const {}, updatedAt = null;

  final Set<String> _hosts;

  /// When the app last checked the list. `null` if it is not on the phone.
  final DateTime? updatedAt;

  int get length => _hosts.length;

  static const maxAge = Duration(days: 7);

  bool isCurrent(DateTime now) =>
      updatedAt != null && now.difference(updatedAt!) < maxAge;

  /// Whether [asciiHost] or a domain above it is on the list.
  bool contains(String asciiHost) {
    var host = asciiHost;
    while (host.endsWith('.')) {
      host = host.substring(0, host.length - 1);
    }
    while (host.contains('.')) {
      if (_hosts.contains(host)) return true;
      host = host.substring(host.indexOf('.') + 1);
    }
    return false;
  }
}

/// All lists that are on in the settings, by [BlocklistSource.id].
@immutable
class Blocklists {
  const Blocklists(this.lists);

  final Map<String, HostList> lists;

  /// The IDs of the lists with [asciiHost].
  List<String> hits(String asciiHost) => [
    for (final MapEntry(key: id, value: list) in lists.entries)
      if (list.contains(asciiHost)) id,
  ];

  /// Whether [asciiHost] is on any list. A hit counts also on an old list.
  /// `null` means that there is no hit, but a list is missing or old, or all
  /// are off: the app cannot say that the host is absent.
  bool? contains(String asciiHost, {DateTime? now}) {
    if (hits(asciiHost).isNotEmpty) return true;
    final time = now ?? DateTime.now();
    return lists.isNotEmpty && lists.values.every((l) => l.isCurrent(time))
        ? false
        : null;
  }
}

/// Downloads whole lists to the phone. The scanned address stays on the phone.
class BlocklistRepository {
  BlocklistRepository(
    this.directory, {
    this.sources = blocklistSources,
    HttpClient Function()? createClient,
  }) : _createClient = createClient ?? HttpClient.new;

  final Directory directory;
  final List<BlocklistSource> sources;
  final HttpClient Function() _createClient;

  static const _timeout = Duration(seconds: 30);
  static const _maxBytes = 40 * 1024 * 1024;

  File _file(BlocklistSource source) =>
      File('${directory.path}/${source.id}.txt');
  File _etag(BlocklistSource source) =>
      File('${directory.path}/${source.id}.etag');

  Iterable<BlocklistSource> _on(Set<String> off) =>
      sources.where((source) => !off.contains(source.id));

  /// Loads all lists except those with an ID in [off].
  Future<Blocklists> load({Set<String> off = const {}}) async => Blocklists({
    for (final source in _on(off)) source.id: await _load(source),
  });

  Future<HostList> _load(BlocklistSource source) async {
    final file = _file(source);
    if (!file.existsSync()) return const HostList.missing();
    final hosts = await compute(
      (job) => job.$1.parse(File(job.$2).readAsStringSync()).toSet(),
      (source, file.path),
    );
    return HostList(hosts, updatedAt: file.lastModifiedSync());
  }

  /// Downloads the lists that are too old, except those with an ID in [off].
  /// Returns the IDs of the lists that are not up to date after this.
  Future<Set<String>> refresh({
    bool force = false,
    bool metered = false,
    Set<String> off = const {},
  }) async {
    directory.createSync(recursive: true);
    final failed = <String>{};
    for (final source in _on(off)) {
      final file = _file(source);
      final fresh =
          file.existsSync() &&
          DateTime.now().difference(file.lastModifiedSync()) <
              (metered ? source.refreshAfterMetered : source.refreshAfter);
      if (fresh && !force) continue;
      try {
        await _download(source).timeout(const Duration(minutes: 3));
      } on Exception catch (e) {
        debugPrint('Blocklist ${source.id}: $e');
        failed.add(source.id);
      }
    }
    return failed;
  }

  /// When the server got the list. Without this data: now.
  static DateTime _published(HttpClientResponse response) {
    final header = response.headers.value(HttpHeaders.lastModifiedHeader);
    try {
      if (header != null) return HttpDate.parse(header);
    } on HttpException {
      // Not a date.
    }
    return DateTime.now();
  }

  /// A server can continue to give a list that nobody updates. Such a list must
  /// not look current, although the app checked it now.
  static void _setAge(File file, DateTime published) {
    final now = DateTime.now();
    final old = now.difference(published) >= HostList.maxAge;
    file.setLastModifiedSync(old ? published : now);
    if (old) throw const HttpException('The list on the server is old');
  }

  Future<void> _download(BlocklistSource source) async {
    final file = _file(source);
    final etag = _etag(source);
    final client = _createClient()..connectionTimeout = _timeout;
    try {
      final request = await client.getUrl(source.url);
      if (file.existsSync() && etag.existsSync()) {
        request.headers.set(
          HttpHeaders.ifNoneMatchHeader,
          etag.readAsStringSync(),
        );
      }
      final response = await request.close().timeout(_timeout);
      if (response.statusCode == HttpStatus.notModified) {
        _setAge(file, etag.lastModifiedSync());
        return;
      }
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Status ${response.statusCode}');
      }
      final bytes = BytesBuilder(copy: false);
      final parts = response.timeout(_timeout).cast<List<int>>();
      await for (final part
          in source.url.path.endsWith('.gz')
              ? parts.transform(gzip.decoder)
              : parts) {
        bytes.add(part);
        if (bytes.length > _maxBytes) throw const HttpException('Too large');
      }
      final text = utf8.decode(bytes.takeBytes(), allowMalformed: true);
      // An error page must not replace a good list.
      if (source.parse(text).isEmpty) throw const FormatException('No hosts');

      if (etag.existsSync()) etag.deleteSync();
      final part = File('${file.path}.part');
      await part.writeAsString(text, flush: true);
      await part.rename(file.path);
      final tag = response.headers.value(HttpHeaders.etagHeader);
      final published = _published(response);
      if (tag != null) {
        etag.writeAsStringSync(tag);
        etag.setLastModifiedSync(published);
      }
      _setAge(file, published);
    } finally {
      client.close(force: true);
    }
  }
}
