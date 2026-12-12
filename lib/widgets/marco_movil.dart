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
    final hilo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color.withValues(alpha: .065);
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
