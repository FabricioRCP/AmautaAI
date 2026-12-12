import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tema.dart';

class LogoAmauta extends StatelessWidget {
  const LogoAmauta({super.key, this.lado = 132});
  final double lado;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Amauta',
    image: true,
    child: CustomPaint(size: Size.square(lado), painter: const SelloAndino()),
  );
}

/// El pliegue del libro continúa el valle entre las dos cumbres.
class SelloAndino extends CustomPainter {
  const SelloAndino();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120);
    final pincel = Paint()
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    void forma(Path p, Color c) => canvas.drawPath(
      p,
      pincel
        ..color = c
        ..style = PaintingStyle.fill,
    );
    void linea(Path p, Color c, double ancho) => canvas.drawPath(
      p,
      pincel
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = ancho,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(2, 2, 116, 116),
        const Radius.circular(32),
      ),
      pincel..color = bosque,
    );
    for (var i = 0; i < 9; i++) {
      final a = -math.pi + i * math.pi / 8;
      final r = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        const Offset(60, 48) + r * 25,
        const Offset(60, 48) + r * 31,
        pincel
          ..color = oro
          ..strokeWidth = 3.5,
      );
    }
    canvas.drawCircle(const Offset(60, 48), 19, pincel..color = oro);
    forma(
      Path()
        ..moveTo(19, 69)
        ..lineTo(46, 31)
        ..lineTo(64, 53)
        ..lineTo(78, 38)
        ..lineTo(102, 70)
        ..close(),
      bosque,
    );
    forma(
      Path()
        ..moveTo(20, 65)
        ..lineTo(46, 36)
        ..lineTo(68, 65)
        ..close(),
      const Color(0xff87b89c),
    );
    forma(
      Path()
        ..moveTo(54, 68)
        ..lineTo(78, 43)
        ..lineTo(100, 67)
        ..close(),
      const Color(0xffdd835c),
    );
    forma(
      Path()
        ..moveTo(35, 48)
        ..lineTo(46, 36)
        ..lineTo(56, 49)
        ..lineTo(48, 46)
        ..lineTo(43, 51)
        ..close(),
      crema,
    );
    forma(
      Path()
        ..moveTo(69, 53)
        ..lineTo(78, 43)
        ..lineTo(86, 52)
        ..lineTo(79, 50)
        ..lineTo(75, 54)
        ..close(),
      crema,
    );
    for (final espejo in [false, true]) {
      canvas.save();
      if (espejo) {
        canvas.translate(120, 0);
        canvas.scale(-1, 1);
      }
      final hoja = Path()
        ..moveTo(18, 59)
        ..quadraticBezierTo(39, 58, 58, 72)
        ..lineTo(58, 94)
        ..quadraticBezierTo(38, 82, 18, 83)
        ..close();
      linea(hoja, bosque, 5);
      forma(hoja, crema);
      linea(
        Path()
          ..moveTo(18, 90)
          ..quadraticBezierTo(35, 89, 57, 100),
        oro,
        3.5,
      );
      linea(
        Path()
          ..moveTo(26, 69)
          ..quadraticBezierTo(40, 70, 51, 78),
        ladera,
        3,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SelloAndino oldDelegate) => false;
}
