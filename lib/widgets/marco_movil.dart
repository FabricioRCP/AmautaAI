import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tema.dart';

class MarcoMovil extends StatelessWidget {
  const MarcoMovil({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, area) {
        if (!kIsWeb || area.maxWidth < 600) return child;
        final alto = math.min(
          880.0,
          area.maxHeight - (area.maxHeight > 540 ? 40 : 0),
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colores.secondaryContainer,
                colores.surface,
                Color.alphaBlend(
                  colores.primary.withValues(alpha: .12),
                  colores.surface,
                ),
              ],
            ),
            color: colores.surface,
          ),
          child: CustomPaint(
            painter: _Tejido(
              colores.brightness == Brightness.light ? bosque : oro,
            ),
            child: Center(
              child: Container(
                width: 430,
                height: alto,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: colores.surface,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: colores.shadow.withValues(alpha: .18),
                      blurRadius: 48,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                // Los menús emergentes también miden el ancho del marco.
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(size: Size(430, alto)),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Motivos textiles en los bordes, fuera del área de lectura.
class _Tejido extends CustomPainter {
  const _Tejido(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final oscuro = color == oro;
    final pincel = Paint();
    void cordillera(List<double> alturas, Color tinta) {
      final p = Path()..moveTo(0, h);
      for (int i = 0; i < alturas.length; i++) {
        p.lineTo(i * w / (alturas.length - 1), h * alturas[i]);
      }
      canvas.drawPath(
        p
          ..lineTo(w, h)
          ..close(),
        pincel..color = tinta,
      );
    }

    final lado = (w - 430) / 2;
    final sol = Offset(w - lado * .55, h * .31);
    final radio = math.min(58.0, lado * .24);
    for (int i = 0; i < 24; i++) {
      final a = i * math.pi / 12;
      final r = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        sol + r * (radio * 1.18),
        sol + r * (radio * 1.37),
        pincel
          ..color = oro.withValues(alpha: .6)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawCircle(
      sol,
      radio,
      pincel..color = oro.withValues(alpha: oscuro ? .53 : .86),
    );
    cordillera([
      .43,
      .52,
      .39,
      .5,
      .44,
      .51,
      .42,
      .38,
      .51,
      .40,
      .54,
      .47,
      .56,
    ], (oscuro ? cumbre : ladera).withValues(alpha: .2));
    cordillera([
      .63,
      .49,
      .60,
      .54,
      .64,
      .56,
      .5,
      .61,
      .46,
      .56,
      .49,
      .65,
      .61,
    ], ladera.withValues(alpha: .38));
    cordillera([
      .66,
      .61,
      .71,
      .64,
      .59,
      .66,
      .71,
      .69,
      .61,
      .7,
      .62,
      .72,
      .64,
    ], pino.withValues(alpha: .6));
    for (int i = 0; i < 12; i++) {
      final y = h * (.72 + i * .028);
      final curva = Path()
        ..moveTo(0, y)
        ..cubicTo(w * .14, y - 95, w * .37, y + 125, w * .64, y - 10)
        ..quadraticBezierTo(w * .8, y - 50, w, y + 14);
      canvas.drawPath(
        Path.from(curva)
          ..lineTo(w, h + 180)
          ..lineTo(0, h + 180)
          ..close(),
        Paint()..color = Color.lerp(ladera, bosque, i / 11)!,
      );
      canvas.drawPath(
        curva,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = oro.withValues(alpha: .48),
      );
    }
    for (final x in [38.0, w - 38]) {
      for (int i = 0; i < 4; i++) {
        final top = h * .13 + i * 34;
        for (int f = -2; f <= 2; f++) {
          for (int j = -2; j <= 2; j++) {
            if (f.abs() + j.abs() == 2) {
              canvas.drawRect(
                Rect.fromCenter(
                  center: Offset(x + 6 * j, top + 6 * f),
                  width: 6,
                  height: 6,
                ),
                Paint()
                  ..color = (i.isEven ? arcilla : color).withValues(alpha: .35),
              );
            }
          }
        }
      }
    }
    final hilo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color.withValues(alpha: .11);
    final rombo = Path()
      ..moveTo(0, -32)
      ..lineTo(12, -32)
      ..lineTo(12, -18)
      ..lineTo(24, -18)
      ..lineTo(24, -6)
      ..lineTo(36, -6)
      ..lineTo(36, 6)
      ..lineTo(24, 6)
      ..lineTo(24, 18)
      ..lineTo(12, 18)
      ..lineTo(12, 32)
      ..lineTo(-12, 32)
      ..lineTo(-12, 18)
      ..lineTo(-24, 18)
      ..lineTo(-24, 6)
      ..lineTo(-36, 6)
      ..lineTo(-36, -6)
      ..lineTo(-24, -6)
      ..lineTo(-24, -18)
      ..lineTo(-12, -18)
      ..lineTo(-12, -32)
      ..close();
    for (final x in [38.0, size.width - 38]) {
      for (double y = 0; y < size.height + 40; y += 94) {
        canvas.drawPath(rombo.shift(Offset(x, y)), hilo);
        canvas.drawPath(
          Path()
            ..moveTo(x, y - 11)
            ..lineTo(x + 11, y)
            ..lineTo(x, y + 11)
            ..lineTo(x - 11, y)
            ..close(),
          hilo,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Tejido oldDelegate) => oldDelegate.color != color;
}
