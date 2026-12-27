import 'package:flutter_test/flutter_test.dart';
import 'package:qr_code_buba/link_safety/idna.dart';

void main() {
  // The ASCII forms come from the `idna` codec of Python.
  const pairs = {
    'münchen.de': 'xn--mnchen-3ya.de',
    'żółw.pl': 'xn--w-uga1v8h.pl',
    'президент.рф': 'xn--d1abbgf6aiiy.xn--p1ai',
    '例え.jp': 'xn--r8jz45g.jp',
    'example.com': 'example.com',
  };
  pairs.forEach((unicode, ascii) {
    test('$unicode <-> $ascii', () {
      expect(hostToAscii(unicode), ascii);
      expect(hostToUnicode(ascii), unicode);
    });
  });

  test('keeps a label with bad Punycode', () {
    for (final host in ['xn--.com', 'xn--a!b.com', 'xn--99999999999.com']) {
      expect(hostToUnicode(host), host);
    }
  });
}
