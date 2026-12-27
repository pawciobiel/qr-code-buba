import 'package:material_ui/material_ui.dart';

import 'mascot.dart';

/// The address of this project. In capitals the code has fewer squares, and
/// GitHub accepts them. From: qrencode -l L -m 0 -t ASCII `text`
const projectCode = [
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

/// Where the code is, if the mascot has 100 units on each side. The white edge
/// is necessary for a scanner.
const projectCodeCard = Rect.fromLTWH(26.5, 62, 47, 47);

/// Draws [code] in the centre of a white [card]. A square has the side [module].
void paintCodeCard(Canvas canvas, Rect card, List<String> code, double module) {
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

/// Buba with a code that opens the page of this project.
class MascotWithCode extends StatelessWidget {
  const MascotWithCode({super.key, required this.width});

  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, width * 1.11),
    painter: const _MascotWithCodePainter(),
  );
}

class _MascotWithCodePainter extends CustomPainter {
  const _MascotWithCodePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const MascotPainter(MascotMood.happy)
        .paint(canvas, Size.square(size.width));
    paintCodeCard(canvas, projectCodeCard, projectCode, 1.55);
  }

  @override
  bool shouldRepaint(_MascotWithCodePainter oldDelegate) => false;
}
