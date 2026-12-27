import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/core.dart';
import 'package:qr_code_buba/widgets/mascot_with_code.dart';

void main() {
  test('the code on the large icon opens the project', () async {
    final icon = File('fastlane/metadata/android/en-US/images/icon.png');
    final code = await const BarcodeReader().read(icon.readAsBytesSync());
    expect(
      code?.text.toLowerCase(),
      'https://github.com/pawciobiel/qr-code-buba',
    );
  });

  testWidgets('the code on the page "About" opens the project', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Center(
        child: RepaintBoundary(
          key: key,
          child: const MascotWithCode(width: 260),
        ),
      ),
    );
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final code = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.6);
      final data = await image.toByteData(format: ImageByteFormat.png);
      return const BarcodeReader().read(data!.buffer.asUint8List());
    });
    expect(
      code?.text.toLowerCase(),
      'https://github.com/pawciobiel/qr-code-buba',
    );
  });
}
