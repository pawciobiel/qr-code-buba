// Draws the launcher icons from the mascot. Run: go-task icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_code_buba/widgets/mascot.dart';

const _green = Color(0xFFBFE8CC);
const _res = 'android/app/src/main/res';

/// The address of this project. In capitals the code has fewer squares, and
/// GitHub accepts them. From: qrencode -l L -m 0 -t ASCII `text`
const _realQr = [
  '#######.##..###.#.#######',
  '#.....#.###...#...#.....#',
  '#.###.#.#.##..##..#.###.#',
  '#.###.#.##..####..#.###.#',
  '#.###.#....#.####.#.###.#',
  '#.....#.#..#....#.#.....#',
  '#######.#.#.#.#.#.#######',
  '.........#.#..###........',
  '##..###....####.#..#.####',
  '...#.#..####..#...#.##...',
  '####..###..#.##.#..#..#..',
  '##.##...#.##..###.##..###',
  '#.#..####.#....##...#....',
  '#.#..#..#....#.###..##...',
  '.....##.##..##.##..#.#.##',
  '..##...##.#.#..##.##.##..',
  '#####.#.###.##..#######.#',
  '........#.####.##...####.',
  '#######..#...####.#.#.##.',
  '#.....#.##...#..#...#....',
  '#.###.#.##.##...######.##',
  '#.###.#..##.##.#####...##',
  '#.###.#..##...#..#..##.#.',
  '#.....#.#.##...#....#..##',
  '#######.#.##.####.###.#.#',
];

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
  // The real code gets a larger card, for the empty edge that a scanner needs.
  final card = real
      ? const Rect.fromLTWH(26.5, 62, 47, 47)
      : const Rect.fromLTWH(30, 64.5, 40, 40);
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
  final code = real ? _realQr : _qr;
  // Whole pixels: all squares of the real code have the same size.
  final module = real ? 6 * 100 / side : 3.0;
  final start = card.center - const Offset(1, 1) * (code.length * module / 2);
  final dark = Paint()
    ..color = Colors.black
    ..isAntiAlias = false;
  for (final (y, row) in code.indexed) {
    for (var x = 0; x < row.length; x++) {
      if (row[x] != '#') continue;
      canvas.drawRect(
        start + Offset(x * module, y * module) & Size.square(module),
        dark,
      );
    }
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
    });
  });
}
