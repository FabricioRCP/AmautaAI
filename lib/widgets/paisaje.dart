import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tema.dart';

/// Paisaje vectorial de cordillera y andenes, dibujado en un lienzo de 400 × 110.
class Paisaje extends CustomPainter {
  const Paisaje();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final escalaX = size.width / 400;
    final escalaY = size.height / 110;
    final pintura = Paint()..isAntiAlias = true;
    canvas.drawCircle(
      Offset(311 * escalaX, 31 * escalaY),
      15 * math.min(escalaX, escalaY),
      pintura..color = oro,
    );
    canvas.scale(escalaX, escalaY);
    final cimas = Path()
      ..moveTo(0, 74)
      ..lineTo(37, 52)
      ..lineTo(67, 60)
      ..lineTo(113, 26)
      ..lineTo(132, 41)
      ..lineTo(149, 32)
      ..lineTo(192, 65)
      ..lineTo(242, 25)
      ..lineTo(263, 38)
      ..lineTo(288, 16)
      ..lineTo(331, 51)
      ..lineTo(360, 32)
      ..lineTo(400, 55)
      ..lineTo(400, 110)
      ..lineTo(0, 110)
      ..close();
    canvas.drawPath(cimas, pintura..color = cumbre);
    final valle = Path()
      ..moveTo(0, 63)
      ..lineTo(40, 80)
      ..lineTo(78, 66)
      ..lineTo(129, 78)
      ..lineTo(166, 47)
      ..lineTo(204, 70)
      ..lineTo(248, 53)
      ..lineTo(297, 76)
      ..lineTo(346, 56)
      ..lineTo(400, 69)
      ..lineTo(400, 110)
      ..lineTo(0, 110)
      ..close();
    canvas.drawPath(valle, pintura..color = ladera);
    final cerro = Path()
      ..moveTo(0, 83)
      ..quadraticBezierTo(66, 53, 132, 84)
      ..quadraticBezierTo(209, 111, 285, 87)
      ..quadraticBezierTo(348, 62, 400, 76)
      ..lineTo(400, 110)
      ..lineTo(0, 110)
      ..close();
    canvas.drawPath(cerro, pintura..color = pino);
    pintura
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = oro.withValues(alpha: .54);
    for (var i = 0; i < 5; i++) {
      final y = i * 7.0;
      canvas.drawPath(
        Path()
          ..moveTo(-4, 88 + y)
          ..quadraticBezierTo(49, 65 + y, 108, 84 + y)
          ..quadraticBezierTo(168, 107 + y, 224, 103 + y),
        pintura,
      );
      canvas.drawPath(
        Path()
          ..moveTo(262, 101 + y)
          ..quadraticBezierTo(338, 70 + y, 407, 83 + y),
        pintura,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(Paisaje oldDelegate) => false;
}
