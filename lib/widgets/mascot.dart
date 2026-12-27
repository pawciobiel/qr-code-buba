import 'package:material_ui/material_ui.dart';

enum MascotMood { happy, worried, alarmed, sleepy }

/// Buba, the bear that checks the codes. Drawn in code, so it is sharp at any
/// size and needs no image files.
class Mascot extends StatelessWidget {
  const Mascot({super.key, this.mood = MascotMood.happy, this.size = 120});

  final MascotMood mood;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: MascotPainter(mood)),
  );
}

class MascotPainter extends CustomPainter {
  const MascotPainter(this.mood);

  final MascotMood mood;

  static const _fur = Color(0xFFEDA9A0);
  static const _shade = Color(0xFFD98488);
  static const _cream = Color(0xFFFFEFE8);
  static const _ink = Color(0xFF3B2618);
  static const _blush = Color(0xB3FF7396);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final fill = Paint()..isAntiAlias = true;
    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    for (final mirrored in const [false, true]) {
      _ear(canvas, _fur, 18, const [
        Offset(17, 13),
        Offset(23, 40),
        Offset(40, 25),
      ], mirrored: mirrored);
      _ear(canvas, _shade, 9, const [
        Offset(19, 16.5),
        Offset(23, 33),
        Offset(33, 23),
      ], mirrored: mirrored);
    }
    canvas
      ..drawOval(const Rect.fromLTRB(9, 14, 91, 94), fill..color = _fur)
      ..drawOval(const Rect.fromLTRB(31, 52, 69, 84), fill..color = _cream)
      ..drawOval(const Rect.fromLTRB(15, 56, 29, 66), fill..color = _blush)
      ..drawOval(const Rect.fromLTRB(71, 56, 85, 66), fill..color = _blush)
      ..drawOval(const Rect.fromLTRB(43, 55, 57, 64), fill..color = _ink);

    for (final x in const [33.0, 67.0]) {
      if (mood == MascotMood.sleepy) {
        canvas.drawArc(
          Rect.fromCenter(center: Offset(x, 45), width: 12, height: 8),
          0.2,
          2.74,
          false,
          line,
        );
        continue;
      }
      final radius = mood == MascotMood.alarmed ? 7.5 : 6.0;
      canvas
        ..drawCircle(Offset(x, 46), radius, fill..color = _ink)
        ..drawCircle(Offset(x + 2, 43.5), 2.2, fill..color = Colors.white);
    }

    switch (mood) {
      case MascotMood.happy:
        canvas.drawPath(
          Path()
            ..moveTo(41, 69)
            ..quadraticBezierTo(50, 81, 59, 69),
          line,
        );
      case MascotMood.sleepy:
        canvas.drawPath(
          Path()
            ..moveTo(45, 71)
            ..quadraticBezierTo(50, 75, 55, 71),
          line,
        );
      case MascotMood.worried:
        canvas
          ..drawLine(const Offset(26, 36), const Offset(38, 32), line)
          ..drawLine(const Offset(74, 36), const Offset(62, 32), line)
          ..drawPath(
            Path()
              ..moveTo(43, 75)
              ..quadraticBezierTo(50, 69, 57, 75),
            line,
          );
      case MascotMood.alarmed:
        canvas
          ..drawLine(const Offset(24, 33), const Offset(39, 37), line)
          ..drawLine(const Offset(76, 33), const Offset(61, 37), line)
          ..drawOval(const Rect.fromLTRB(44, 68, 56, 80), fill..color = _ink);
    }
  }

  /// A triangle. The thick outline with round joins makes the corners round.
  void _ear(
    Canvas canvas,
    Color color,
    double rounding,
    List<Offset> corners, {
    required bool mirrored,
  }) {
    final path = Path()
      ..addPolygon([
        for (final c in corners) mirrored ? Offset(100 - c.dx, c.dy) : c,
      ], true);
    final paint = Paint()
      ..color = color
      ..strokeWidth = rounding
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(path, paint)
      ..drawPath(path, paint..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(MascotPainter oldDelegate) => oldDelegate.mood != mood;
}
