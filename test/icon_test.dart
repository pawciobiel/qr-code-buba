import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/core.dart';

void main() {
  test('the code on the large icon opens the project', () async {
    final icon = File('fastlane/metadata/android/en-US/images/icon.png');
    final code = await const BarcodeReader().read(icon.readAsBytesSync());
    expect(
      code?.text.toLowerCase(),
      'https://github.com/pawciobiel/qr-code-buba',
    );
  });
}
