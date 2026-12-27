/// The part of internationalised domain names that the app needs: Unicode
/// labels to and from the ASCII form (`żółw` <-> `xn--w-uga1v8h`), RFC 3492.
library;

const int _base = 36, _tMin = 1, _tMax = 26, _skew = 38, _damp = 700;
const int _initialBias = 72, _initialN = 128;

/// The ASCII form of a lower-case [host].
String hostToAscii(String host) => host.split('.').map(_labelToAscii).join('.');

/// The readable form of an ASCII [host]. A label that is not valid Punycode
/// stays as it is.
String hostToUnicode(String host) => host
    .split('.')
    .map(
      (label) => label.startsWith('xn--')
          ? _decode(label.substring(4)) ?? label
          : label,
    )
    .join('.');

String _labelToAscii(String label) =>
    label.codeUnits.every((c) => c < 128) ? label : 'xn--${_encode(label)}';

int _adapt(int delta, int points, {required bool first}) {
  var d = first ? delta ~/ _damp : delta ~/ 2;
  d += d ~/ points;
  var k = 0;
  while (d > ((_base - _tMin) * _tMax) ~/ 2) {
    d ~/= _base - _tMin;
    k += _base;
  }
  return k + (_base - _tMin + 1) * d ~/ (d + _skew);
}

int _threshold(int k, int bias) => (k - bias).clamp(_tMin, _tMax);

int _digitToChar(int digit) => digit < 26 ? 0x61 + digit : 0x30 + digit - 26;

int? _charToDigit(int char) => switch (char) {
  >= 0x61 && <= 0x7A => char - 0x61,
  >= 0x41 && <= 0x5A => char - 0x41,
  >= 0x30 && <= 0x39 => char - 0x30 + 26,
  _ => null,
};

String _encode(String label) {
  final input = label.runes.toList();
  final output = input.where((c) => c < 128).toList();
  final basic = output.length;
  if (basic > 0) output.add(0x2D);
  var n = _initialN, delta = 0, bias = _initialBias, handled = basic;
  while (handled < input.length) {
    final next = input.where((c) => c >= n).reduce((a, b) => a < b ? a : b);
    delta += (next - n) * (handled + 1);
    n = next;
    for (final c in input) {
      if (c < n) delta++;
      if (c != n) continue;
      var q = delta;
      for (var k = _base; ; k += _base) {
        final t = _threshold(k, bias);
        if (q < t) break;
        output.add(_digitToChar(t + (q - t) % (_base - t)));
        q = (q - t) ~/ (_base - t);
      }
      output.add(_digitToChar(q));
      bias = _adapt(delta, handled + 1, first: handled == basic);
      delta = 0;
      handled++;
    }
    delta++;
    n++;
  }
  return String.fromCharCodes(output);
}

String? _decode(String text) {
  final split = text.lastIndexOf('-');
  final output = split > 0
      ? text.substring(0, split).codeUnits.toList()
      : <int>[];
  var n = _initialN, i = 0, bias = _initialBias;
  var at = split > 0 ? split + 1 : 0;
  if (at >= text.length) return null;
  while (at < text.length) {
    final start = i;
    var weight = 1;
    for (var k = _base; ; k += _base) {
      if (at >= text.length) return null;
      final digit = _charToDigit(text.codeUnitAt(at++));
      if (digit == null) return null;
      i += digit * weight;
      if (i > 0x7FFFFFFF) return null;
      final t = _threshold(k, bias);
      if (digit < t) break;
      weight *= _base - t;
    }
    final length = output.length + 1;
    bias = _adapt(i - start, length, first: start == 0);
    n += i ~/ length;
    i %= length;
    if (n > 0x10FFFF || (n >= 0xD800 && n <= 0xDFFF)) return null;
    output.insert(i++, n);
  }
  return String.fromCharCodes(output);
}
