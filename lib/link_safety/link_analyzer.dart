import 'dart:convert';

import 'idna.dart';
import 'link_report.dart';

/// Tells whether a host, or a domain above it, is on a blocklist. `null` means
/// that no current list is available.
typedef BlocklistLookup = bool? Function(String asciiHost);

/// Checks an `http(s)` link without any network access.
///
/// Returns `null` for a link that the app must refuse. Browsers repair broken
/// links, and Dart repairs them differently. For a link that is not strictly
/// correct, the site on the screen could differ from the site that opens.
LinkReport? analyzeLink(
  String text, {
  required BlocklistLookup isBlocked,
  bool openSocialMedia = true,
}) {
  if (_forbiddenInLink.hasMatch(text)) return null;
  final match = _link.firstMatch(text);
  if (match == null) return null;

  final scheme = match[1]!.toLowerCase();
  final authority = match[2]!;
  final rest = match[3]!;

  final at = authority.lastIndexOf('@');
  final userInfo = at < 0 ? '' : authority.substring(0, at + 1);
  final hostPort = _hostPort.firstMatch(authority.substring(at + 1));
  if (hostPort == null) return null;

  final ipv6 = hostPort[1]!.startsWith('[');
  final host = hostPort[1]!.toLowerCase();
  if (!ipv6 && !_validHost(host)) return null;
  final asciiHost = ipv6 ? host : hostToAscii(host);

  final Uri uri;
  try {
    final port = hostPort[2] == null ? '' : ':${hostPort[2]}';
    uri = Uri.parse('$scheme://$userInfo$asciiHost$port$rest');
    // The check of our own parser against the one of Dart.
    if (uri.host != (ipv6 ? host.substring(1, host.length - 1) : asciiHost)) {
      return null;
    }
    if (uri.port < 1 || uri.port > 65535) return null;
  } on FormatException {
    return null;
  }

  final readableHost = ipv6 ? host : hostToUnicode(asciiHost);
  final raw = [
    ..._split(uri.query),
    // Some sites put parameters after `#`.
    if (uri.fragment.contains('=')) ..._split(uri.fragment),
  ];
  final parameters = [
    for (final (name, value) in raw)
      LinkParameter(_decode(name), _decode(value)),
    if (uri.fragment.isNotEmpty && !uri.fragment.contains('='))
      LinkParameter('#', _decode(uri.fragment, plusIsSpace: false)),
  ];
  final path = _decode(uri.path, plusIsSpace: false);
  final blocked = isBlocked(asciiHost);

  final found = <LinkWarning>{
    if (blocked == null) LinkWarning.blocklistUnavailable,
    if (blocked ?? false) LinkWarning.blocklisted,
    if (scheme == 'http') LinkWarning.notEncrypted,
    if (at >= 0) LinkWarning.misleadingUserInfo,
    if (readableHost.split('.').any(_mixesAlphabets))
      LinkWarning.mixedAlphabets,
    if (asciiHost.contains('xn--')) LinkWarning.specialLetters,
    if (ipv6 || _isNumericOrLocal(asciiHost)) LinkWarning.numericAddress,
    // Dart drops the default port of the scheme.
    if (uri.hasPort) LinkWarning.unusualPort,
    if (_isSocialMedia(asciiHost)) LinkWarning.socialMedia,
    if (_shorteners.contains(_withoutWww(asciiHost))) LinkWarning.shortener,
    if (_isProgram(path) || parameters.any((p) => _isProgram(p.value)))
      LinkWarning.programFile,
    if (_isLink(path) || parameters.any((p) => _hidesLink(p.value)))
      LinkWarning.nestedLink,
    if (parameters.any((p) => looksEncoded(p.value))) LinkWarning.encodedData,
    if (parameters.any((p) => p.value.isNotEmpty && _isSensitive(p.name)))
      LinkWarning.sensitiveParameter,
    if (hasHiddenCharacters(path) ||
        parameters.any(
          (p) => hasHiddenCharacters(p.name) || hasHiddenCharacters(p.value),
        ))
      LinkWarning.hiddenCharacters,
  };

  return LinkReport(
    uri: uri,
    host: readableHost,
    asciiHost: asciiHost,
    parameters: List.unmodifiable(parameters),
    warnings: List.unmodifiable(LinkWarning.values.where(found.contains)),
    openSocialMedia: openSocialMedia,
  );
}

/// Whether [value] is a long block of Base64, Base64url, hex or JWT.
bool looksEncoded(String value) {
  // A `+` of Base64 arrives here as a space.
  final text = value.replaceAll(' ', '+');
  if (text.length < 40) return false;
  if (_hex.hasMatch(text) || _jwt.hasMatch(text)) return true;
  // Normal words joined with `-` do not have all three groups.
  return _base64.hasMatch(text) &&
      text.contains(RegExp('[a-z]')) &&
      text.contains(RegExp('[A-Z]')) &&
      text.contains(RegExp('[0-9]'));
}

bool hasHiddenCharacters(String text) => _hidden.hasMatch(text);

/// [text] with each invisible character replaced by its code, for the screen.
String revealHidden(String text) => text.replaceAllMapped(
  _hidden,
  (m) =>
      '[U+${m[0]!.runes.first.toRadixString(16).toUpperCase().padLeft(4, '0')}]',
);

final _link = RegExp(r'^(https?)://([^/?#]+)(.*)$', caseSensitive: false);
final _hostPort = RegExp(r'^(\[[0-9a-fA-F:.]+\]|[^:\[\]]+)(?::(\d{1,5}))?$');

/// Space, control characters, and `\`, which browsers read as `/`.
final _forbiddenInLink = RegExp(r'[\x00-\x20\x7F-\xA0\\]');

/// Control, zero-width, direction and filler characters.
final _hidden = RegExp(
  '[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F-\u009F\u00AD\u034F\u061C'
  '\u115F\u1160\u17B4\u17B5\u180E\u200B-\u200F\u2028-\u202E\u2060-\u206F'
  '\u3164\uFEFF\uFFA0]|[\u{E0000}-\u{E007F}]',
  unicode: true,
);

/// Letters, digits and `-`, `_`. A browser changes other characters: `％` and
/// `。` become `%` and `.`, and `ｅ` becomes `e`.
final _label = RegExp(r'^[\p{L}\p{N}\p{Mc}\p{Mn}_-]{1,63}$', unicode: true);
final _changedByBrowser = RegExp(
  '[\u0300-\u036F\u2000-\u2BFF\u3000-\u3004\uFB00-\uFFFF]|[\u{1D400}-\u{1F2FF}]',
  unicode: true,
);

bool _validHost(String host) {
  final name = host.endsWith('.') ? host.substring(0, host.length - 1) : host;
  return name.length <= 253 &&
      !hasHiddenCharacters(name) &&
      !_changedByBrowser.hasMatch(name) &&
      name.split('.').every(_label.hasMatch);
}

final _latin = RegExp(r'\p{Script=Latin}', unicode: true);
final _cyrillic = RegExp(r'\p{Script=Cyrillic}', unicode: true);
final _greek = RegExp(r'\p{Script=Greek}', unicode: true);
final _armenian = RegExp(r'\p{Script=Armenian}', unicode: true);

bool _mixesAlphabets(String label) =>
    [
      _latin,
      _cyrillic,
      _greek,
      _armenian,
    ].where((s) => s.hasMatch(label)).length >
    1;

/// `192.168.0.1`, but also `2130706433` and `0x7f.1`, which browsers accept,
/// and names without a dot.
bool _isNumericOrLocal(String host) {
  final labels = host.split('.')..removeWhere((l) => l.isEmpty);
  return labels.length < 2 ||
      RegExp(r'^(\d+|0x[0-9a-f]*)$').hasMatch(labels.last) ||
      const {
        'local',
        'lan',
        'home',
        'internal',
        'localhost',
      }.contains(labels.last);
}

/// Also `m.facebook.com` and other names below a social network.
bool _isSocialMedia(String host) {
  final name = host.endsWith('.') ? host.substring(0, host.length - 1) : host;
  return _socialMedia.any((s) => name == s || name.endsWith('.$s'));
}

String _withoutWww(String host) =>
    host.startsWith('www.') ? host.substring(4) : host;

List<(String, String)> _split(String query) => [
  for (final part in query.split('&'))
    if (part.isNotEmpty)
      switch (part.indexOf('=')) {
        -1 => (part, ''),
        final i => (part.substring(0, i), part.substring(i + 1)),
      },
];

String _decode(String text, {bool plusIsSpace = true}) {
  try {
    return plusIsSpace
        ? Uri.decodeQueryComponent(text)
        : Uri.decodeComponent(text);
  } on Object {
    return text; // Not valid UTF-8: show it as it is.
  }
}

final _nested = RegExp(r'^//[^/]|[a-z][a-z0-9+.-]*://', caseSensitive: false);

bool _isLink(String text) => _nested.hasMatch(text);

/// Looks for a link in [value], also if it is encoded twice or in Base64.
bool _hidesLink(String value) {
  if (_isLink(value) || _isLink(_decode(value))) return true;
  final text = value.replaceAll(' ', '+').replaceAll('=', '');
  if (text.length < 12 || text.length % 4 == 1) return false;
  try {
    final bytes = base64.decode(base64.normalize(text));
    return RegExp(
      'https?://',
      caseSensitive: false,
    ).hasMatch(latin1.decode(bytes));
  } on FormatException {
    return false;
  }
}

bool _isProgram(String text) => _program.hasMatch(text);

/// Not `.com`: it is also the end of most site names.
final _program = RegExp(
  r'\.(apk|apks|apkm|xapk|aab|exe|msi|bat|cmd|scr|pif|js|jar|vbs|ps1|sh|'
  r'dmg|pkg|deb|rpm|iso|lnk|hta)$',
  caseSensitive: false,
);

bool _isSensitive(String name) =>
    _sensitive.contains(name.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), ''));

const _sensitive = {
  'token', 'accesstoken', 'refreshtoken', 'idtoken', 'authtoken', 'auth', //
  'password', 'passwd', 'pass', 'pwd', 'haslo', 'secret', 'clientsecret',
  'session', 'sessionid', 'sid', 'phpsessid', 'jsessionid', 'jwt',
  'apikey', 'privatekey', 'otp', 'pin', 'cvv', 'cvc', 'card', 'cardnumber',
  'iban', 'pesel', 'blik', 'seed', 'mnemonic',
};

final _base64 = RegExp(r'^[A-Za-z0-9+/_-]+={0,2}$');
final _hex = RegExp(r'^[0-9a-fA-F]+$');
final _jwt = RegExp(r'^eyJ[\w-]+\.[\w-]+\.[\w-]*$');

/// Networks, chats, video sites, and pages with links to profiles.
const _socialMedia = {
  'facebook.com', 'fb.com', 'fb.me', 'fb.watch', 'messenger.com', 'm.me', //
  'instagram.com', 'instagr.am', 'ig.me', 'threads.net', 'threads.com',
  'tiktok.com', 'snapchat.com', 'x.com', 'twitter.com', 'bsky.app',
  'discord.com', 'discord.gg', 'telegram.me', 'telegram.org', 't.me',
  'whatsapp.com', 'wa.me', 'reddit.com', 'redd.it', 'pinterest.com', 'pin.it',
  'tumblr.com', 'twitch.tv', 'kick.com', 'bereal.com', 'bere.al',
  'linkedin.com', 'vk.com', 'ok.ru', 'onlyfans.com', 'ask.fm', 'ngl.link',
  'linktr.ee', 'lnk.bio', 'beacons.ai',
  'youtube.com', 'youtu.be', 'youtube-nocookie.com', 'vimeo.com',
};

const _shorteners = {
  'bit.ly', 'bitly.com', 'tinyurl.com', 't.co', 'goo.gl', 'is.gd', 'v.gd', //
  'ow.ly', 'buff.ly', 'cutt.ly', 'rb.gy', 'shorturl.at', 'rebrand.ly',
  'tiny.cc', 'tiny.pl', 't.ly', 's.id', 'lnkd.in', 'qrco.de', 'qr.ae',
  'bl.ink', 'short.io', 'shorturl.com', 'soo.gd', 'clck.ru', 'surl.li',
  'u.to', 'kutt.it', 'dub.sh', 'l.ead.me', 'me-qr.com', 'q-r.to', 'qr.io',
};
