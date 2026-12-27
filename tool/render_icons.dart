// Draws the launcher icons from the mascot. Run: go-task icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_code_buba/widgets/mascot.dart';
import 'package:qr_code_buba/widgets/mascot_with_code.dart';

const _green = Color(0xFFBFE8CC);
const _res = 'android/app/src/main/res';

/// Not a real code: with larger squares, it is clear also on a small icon.
const _qr = [
  '#####.#####',
  '#...#.#...#',
  '#.#.#.#.#.#',
  '#...#.#...#',
  '#####.#####',
  '.....#.#...',
  '#####.##.##',
  '#...#..#.#.',
  '#.#.#.##..#',
  '#...#.#.##.',
  '#####..#.##',
];

/// Buba with a QR code in the mouth. A [real] code needs a large icon.
void _paintIcon(Canvas canvas, double side, {required bool real}) {
  const MascotPainter(MascotMood.happy).paint(canvas, Size.square(side));
  // The painter leaves the canvas with 100 units on each side.
  if (real) {
    // Whole pixels: all squares have the same size.
    paintCodeCard(canvas, projectCodeCard, projectCode, 6 * 100 / side);
  } else {
    paintCodeCard(canvas, const Rect.fromLTWH(30, 64.5, 40, 40), _qr, 3);
  }
}

Future<void> _render(
  String path,
  int size, {
  required double mascot,
  bool real = false,
  void Function(Canvas, double)? background,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final side = size.toDouble();
  background?.call(canvas, side);
  final inner = side * mascot;
  // The code is below the chin, so move all up a little.
  canvas.translate((side - inner) / 2, (side - inner) / 2 - inner * 0.03);
  _paintIcon(canvas, inner, real: real);
  final image = await recorder.endRecording().toImage(size, size);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

/// The wide picture for the top of the page on Google Play.
Future<void> _renderFeatureGraphic(String path) async {
  for (final weight in ['Regular', 'Black']) {
    final font = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/Roboto-$weight.ttf',
    ).readAsBytesSync();
    await (FontLoader(
      'Roboto$weight',
    )..addFont(Future.value(ByteData.sublistView(font)))).load();
  }
  const size = Size(1024, 500);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = _green);

  void write(String text, String font, double fontSize, double top) =>
      (TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: font,
            fontSize: fontSize,
            height: 1.1,
            color: const Color(0xFF12452A),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 500)).paint(canvas, Offset(470, top));
  write('QR Code\nBuba', 'RobotoBlack', 92, 105);
  write('See where a link goes\nbefore you open it', 'RobotoRegular', 40, 325);

  canvas.translate(65, 60);
  _paintIcon(canvas, 350, real: true);
  final image = await recorder.endRecording().toImage(1024, 500);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  testWidgets('icons', (tester) async {
    await tester.runAsync(() async {
      const scales = {
        'mdpi': 1.0,
        'hdpi': 1.5,
        'xhdpi': 2.0,
        'xxhdpi': 3.0,
        'xxxhdpi': 4.0, //
      };
      for (final MapEntry(key: name, value: scale) in scales.entries) {
        await _render(
          '$_res/mipmap-$name/ic_launcher.png',
          (48 * scale).round(),
          mascot: 0.76,
          background: (canvas, side) => canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(0, 0, side, side),
              Radius.circular(side * 0.24),
            ),
            Paint()..color = _green,
          ),
        );
        // The launcher can cut all but the centre 66 of 108.
        await _render(
          '$_res/mipmap-$name/ic_launcher_foreground.png',
          (108 * scale).round(),
          mascot: 0.54,
        );
      }
      await _render(
        'fastlane/metadata/android/en-US/images/icon.png',
        512,
        mascot: 0.76,
        real: true,
        background: (canvas, side) => canvas.drawRect(
          Rect.fromLTWH(0, 0, side, side),
          Paint()..color = _green,
        ),
      );
      await _renderFeatureGraphic(
        'fastlane/metadata/android/en-US/images/featureGraphic.png',
      );
    });
  });
}
