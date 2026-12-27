import 'package:flutter/foundation.dart';

/// What is in a QR code. Only a [WebContent] can ever be opened.
@immutable
sealed class ScannedContent {
  const ScannedContent();

  /// Sorts [raw] by its prefix. Text that the app does not know is a
  /// [TextContent]; a prefix that can start another app is a [RefusedContent].
  factory ScannedContent.parse(String raw) {
    final text = raw.trim();
    final lower = text.toLowerCase();
    if (lower.startsWith('https://') || lower.startsWith('http://')) {
      return WebContent(text);
    }
    if (_www.hasMatch(text)) return WebContent('https://$text');
    if (lower.startsWith('wifi:')) return WifiContent._parse(text);
    if (lower.startsWith('tel:')) {
      return PhoneContent(_decode(text.substring(4)));
    }
    if (lower.startsWith('mailto:')) return _mail(text.substring(7));
    if (lower.startsWith('matmsg:')) {
      final fields = _fields(text.substring(7));
      return EmailContent(
        address: fields['TO'] ?? '',
        subject: fields['SUB'] ?? '',
        body: fields['BODY'] ?? '',
      );
    }
    for (final prefix in const ['smsto:', 'sms:', 'mmsto:', 'mms:']) {
      if (lower.startsWith(prefix)) return _sms(text.substring(prefix.length));
    }
    final scheme = _scheme.firstMatch(lower)?[1];
    if (scheme != null && !_textFormats.contains(scheme)) {
      return RefusedContent(scheme);
    }
    return TextContent(raw);
  }
}

class WebContent extends ScannedContent {
  const WebContent(this.link);
  final String link;
}

/// A link that is not `http(s)`: `javascript:`, `intent:`, `file:`...
class RefusedContent extends ScannedContent {
  const RefusedContent(this.scheme);
  final String scheme;
}

class TextContent extends ScannedContent {
  const TextContent(this.text);
  final String text;
}

class PhoneContent extends ScannedContent {
  const PhoneContent(this.number);
  final String number;
}

class SmsContent extends ScannedContent {
  const SmsContent({required this.number, required this.message});
  final String number;
  final String message;
}

class EmailContent extends ScannedContent {
  const EmailContent({
    required this.address,
    required this.subject,
    required this.body,
  });
  final String address;
  final String subject;
  final String body;
}

class WifiContent extends ScannedContent {
  const WifiContent({
    required this.name,
    required this.password,
    required this.security,
  });

  factory WifiContent._parse(String text) {
    final fields = _fields(text.substring(5));
    final type = (fields['T'] ?? '').toUpperCase();
    return WifiContent(
      name: _unquote(fields['S'] ?? ''),
      password: _unquote(fields['P'] ?? ''),
      security: type == 'NOPASS' ? '' : type,
    );
  }

  final String name;
  final String password;

  /// `WPA`, `WEP`, `SAE`... Empty for an open network.
  final String security;

  bool get isOpen => security.isEmpty && password.isEmpty;
}

final _www = RegExp(r'^www\.[^\s/]+\.[^\s/]+', caseSensitive: false);
final _scheme = RegExp(r'^([a-z][a-z0-9+.-]*):\S');

/// Formats with a prefix that carry only data.
const _textFormats = {'begin', 'mecard', 'geo', 'bcd', 'spc', 'isbn', 'urn'};

String _decode(String text) {
  try {
    return Uri.decodeComponent(text);
  } on Object {
    return text;
  }
}

/// `KEY:value;KEY:value;;`, where `\` escapes the next character.
Map<String, String> _fields(String text) {
  final result = <String, String>{};
  final part = StringBuffer();
  String? key;
  void end() {
    if (key != null) result.putIfAbsent(key!, part.toString);
    key = null;
    part.clear();
  }

  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (c == r'\' && i + 1 < text.length) {
      part.write(text[++i]);
    } else if (c == ';') {
      end();
    } else if (c == ':' && key == null) {
      key = part.toString().trim().toUpperCase();
      part.clear();
    } else {
      part.write(c);
    }
  }
  end();
  return result;
}

String _unquote(String text) =>
    text.length > 1 && text.startsWith('"') && text.endsWith('"')
    ? text.substring(1, text.length - 1)
    : text;

(String, Map<String, String>) _headers(String text) {
  final mark = text.indexOf('?');
  if (mark < 0) return (text, const {});
  return (
    text.substring(0, mark),
    {
      for (final part in text.substring(mark + 1).split('&'))
        if (part.contains('='))
          part.substring(0, part.indexOf('=')).toLowerCase(): _decode(
            part.substring(part.indexOf('=') + 1),
          ),
    },
  );
}

EmailContent _mail(String text) {
  final (address, headers) = _headers(text);
  return EmailContent(
    address: _decode(address),
    subject: headers['subject'] ?? '',
    body: headers['body'] ?? '',
  );
}

SmsContent _sms(String text) {
  final (target, headers) = _headers(text);
  final colon = target.indexOf(':');
  return SmsContent(
    number: _decode(colon < 0 ? target : target.substring(0, colon)),
    message: headers['body'] ?? (colon < 0 ? '' : target.substring(colon + 1)),
  );
}
