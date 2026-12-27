// Draws the launcher icons from the mascot. Run: go-task icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_code_buba/widgets/mascot.dart';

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

/// Buba with a QR code in the mouth.
void _paintIcon(Canvas canvas, double side) {
  const MascotPainter(MascotMood.happy).paint(canvas, Size.square(side));
  // The painter leaves the canvas with 100 units on each side.
  const card = Rect.fromLTWH(30, 64.5, 40, 40);
  final shape = RRect.fromRectAndRadius(card, const Radius.circular(5));
  canvas
    ..drawRRect(shape, Paint()..color = Colors.white)
    ..drawRRect(
      shape,
      Paint()
        ..color = const Color(0xFF3B2618)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  const module = 3.0;
  final dark = Paint()
    ..color = Colors.black
    ..isAntiAlias = false;
  for (final (y, row) in _qr.indexed) {
    for (var x = 0; x < row.length; x++) {
      if (row[x] != '#') continue;
      canvas.drawRect(
        Rect.fromLTWH(33.5 + x * module, 68 + y * module, module, module),
        dark,
      );
    }
  }
}

Future<void> _render(
  String path,
  int size, {
  required double mascot,
  void Function(Canvas, double)? background,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final side = size.toDouble();
  background?.call(canvas, side);
  final inner = side * mascot;
  // The code is below the chin, so move all up a little.
  canvas.translate((side - inner) / 2, (side - inner) / 2 - inner * 0.03);
  _paintIcon(canvas, inner);
  final image = await recorder.endRecording().toImage(size, size);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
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
        background: (canvas, side) => canvas.drawRect(
          Rect.fromLTWH(0, 0, side, side),
          Paint()..color = _green,
        ),
      );
    });
  });
}
