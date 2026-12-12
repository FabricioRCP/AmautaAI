import 'package:material_ui/material_ui.dart';

import '../theme/tema.dart';
import '../widgets/paisaje.dart';
import '../widgets/logo_amauta.dart';

// Incluye la transición final hacia el directorio.
const duracionBienvenida = Duration(seconds: 5);

class Bienvenida extends StatefulWidget {
  const Bienvenida({super.key, required this.inicio});
  final Widget inicio;

  @override
  State<Bienvenida> createState() => _BienvenidaState();
}

class _BienvenidaState extends State<Bienvenida>
    with SingleTickerProviderStateMixin {
  static const inicioSalida = .92;
  bool revelar = false;
  late final animacion = AnimationController(
    vsync: this,
    duration: duracionBienvenida,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void initState() {
    super.initState();
    animacion.addListener(() {
      if ((!revelar && animacion.value >= inicioSalida) ||
          animacion.isCompleted) {
        setState(() => revelar = true);
      }
    });
    animacion.forward();
  }

  @override
  void dispose() {
    animacion.dispose();
    super.dispose();
  }

  Animation<double> tramo(double inicio, double fin) => animacion.drive(
    CurveTween(curve: Interval(inicio, fin, curve: Curves.easeInOutCubic)),
  );

  @override
  Widget build(BuildContext context) {
    final reducido = MediaQuery.disableAnimationsOf(context);
    final textos = Theme.of(context).textTheme;
    final logo = tramo(0, .26);
    final salida = tramo(inicioSalida, 1);

    Widget entrada(Widget contenido, Animation<double> avance) {
      if (reducido) return contenido;
      return FadeTransition(
        opacity: avance,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .28),
            end: Offset.zero,
          ).animate(avance),
          child: contenido,
        ),
      );
    }

    const montana = LogoAmauta();
    final portada = Material(
      color: bosque,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -.24),
                radius: .64,
                colors: [
                  Color.alphaBlend(oro.withValues(alpha: .16), bosque),
                  bosque,
                ],
              ),
            ),
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              widthFactor: 1,
              heightFactor: .22,
              child: CustomPaint(painter: Paisaje()),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: const Alignment(0, -.15),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (reducido)
                        montana
                      else
                        FadeTransition(
                          opacity: logo,
                          child: ScaleTransition(
                            scale: Tween(begin: .66, end: 1.0).animate(logo),
                            child: montana,
                          ),
                        ),
                      entrada(
                        Text(
                          'Amauta',
                          style: textos.displayMedium!.copyWith(color: crema),
                        ),
                        tramo(.20, .44),
                      ),
                      const SizedBox(height: 16),
                      entrada(
                        Text(
                          'Educación que nace\nde tu comunidad',
                          textAlign: TextAlign.center,
                          style: textos.titleMedium!.copyWith(
                            color: crema,
                            height: 1.4,
                          ),
                        ),
                        tramo(.44, .68),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    // En modo de movimiento reducido se conserva el tiempo con una portada fija.
    return Stack(
      fit: StackFit.expand,
      children: [
        if (revelar)
          IgnorePointer(ignoring: !animacion.isCompleted, child: widget.inicio),
        if (!animacion.isCompleted)
          if (reducido)
            portada
          else
            FadeTransition(opacity: ReverseAnimation(salida), child: portada),
      ],
    );
  }
}
