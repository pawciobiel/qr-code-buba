import 'package:flutter_test/flutter_test.dart';
import 'package:qr_code_buba/link_safety/scanned_content.dart';

T parse<T extends ScannedContent>(String text) {
  final content = ScannedContent.parse(text);
  expect(content, isA<T>());
  return content as T;
}

void main() {
  test('web links', () {
    expect(parse<WebContent>(' HTTP://A.PL \n').link, 'HTTP://A.PL');
    expect(
      parse<WebContent>('www.example.com/x').link,
      'https://www.example.com/x',
    );
  });

  test('refuses other schemes', () {
    for (final (text, scheme) in [
      ('javascript:alert(1)', 'javascript'),
      ('JavaScript:alert(1)', 'javascript'),
      ('intent://x#Intent;end', 'intent'),
      ('file:///sdcard/x', 'file'),
      ('data:text/html,x', 'data'),
      ('market://details?id=x', 'market'),
      ('otpauth://totp/x?secret=y', 'otpauth'),
    ]) {
      expect(parse<RefusedContent>(text).scheme, scheme);
    }
  });

  test('plain text', () {
    for (final text in [
      'Hello', 'Uwaga: pies', 'example.com', '', '5901234123457', //
      'BEGIN:VCARD\nFN:Buba\nEND:VCARD',
    ]) {
      expect(parse<TextContent>(text).text, text);
    }
  });

  test('Wi-Fi with escaped characters', () {
    final wifi = parse<WifiContent>(
      r'WIFI:T:WPA;S:Dom\;1;P:a\:b\\c:d;H:true;;',
    );
    expect(wifi.name, 'Dom;1');
    expect(wifi.password, r'a:b\c:d');
    expect(wifi.security, 'WPA');
    expect(wifi.isOpen, isFalse);
  });

  test('open Wi-Fi', () {
    final wifi = parse<WifiContent>('WIFI:S:"Cafe";T:nopass;;');
    expect(wifi.name, 'Cafe');
    expect(wifi.isOpen, isTrue);
  });

  test('phone, SMS and e-mail', () {
    expect(parse<PhoneContent>('tel:+48123456789').number, '+48123456789');
    for (final text in ['SMSTO:7000:Win: now', 'sms:7000?body=Win%3A%20now']) {
      final sms = parse<SmsContent>(text);
      expect((sms.number, sms.message), ('7000', 'Win: now'));
    }
    final mail = parse<EmailContent>('mailto:a@b.pl?subject=Hi%20you&body=x');
    expect((mail.address, mail.subject, mail.body), ('a@b.pl', 'Hi you', 'x'));
    final docomo = parse<EmailContent>('MATMSG:TO:a@b.pl;SUB:Hi;BODY:x;;');
    expect(
      (docomo.address, docomo.subject, docomo.body),
      ('a@b.pl', 'Hi', 'x'),
    );
  });
}
