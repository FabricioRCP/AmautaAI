import 'package:material_ui/material_ui.dart';

Duration tiempo(BuildContext context, [int ms = 240]) =>
    Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : ms);

PageRoute<void> rutaSuave(BuildContext context, WidgetBuilder construir) {
  return PageRouteBuilder<void>(
    transitionDuration: tiempo(context, 310),
    reverseTransitionDuration: tiempo(context),
    pageBuilder: (context, _, _) => construir(context),
    transitionsBuilder: (_, animacion, _, child) {
      final avance = animacion.drive(CurveTween(curve: Curves.easeOutCubic));
      return FadeTransition(
        opacity: avance,
        child: ScaleTransition(
          scale: Tween(begin: .975, end: 1.0).animate(avance),
          child: SlideTransition(
            position: Tween(
              begin: const Offset(.055, 0),
              end: Offset.zero,
            ).animate(avance),
            child: child,
          ),
        ),
      );
    },
  );
}

// El hijo permanece montado al cambiar de pestaña para conservar su estado.
class EntradaSuave extends StatefulWidget {
  const EntradaSuave({
    super.key,
    required this.child,
    this.paso,
    this.orden = 0,
  });
  final Widget child;
  final int? paso;
  final int orden;

  @override
  State<EntradaSuave> createState() => _EntradaSuaveState();
}

class _EntradaSuaveState extends State<EntradaSuave>
    with SingleTickerProviderStateMixin {
  late final animacion = AnimationController(vsync: this);

  void reproducir() {
    if (MediaQuery.disableAnimationsOf(context)) {
      animacion.value = 1;
      return;
    }
    animacion.duration = Duration(milliseconds: 260 + 30 * widget.orden);
    animacion.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (animacion.isDismissed || MediaQuery.disableAnimationsOf(context)) {
      reproducir();
    }
  }

  @override
  void didUpdateWidget(EntradaSuave oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paso != widget.paso) reproducir();
  }

  @override
  void dispose() {
    animacion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final avance = animacion.drive(
      CurveTween(
        curve: Interval(
          30 * widget.orden / (260 + 30 * widget.orden),
          1,
          curve: Curves.easeOutCubic,
        ),
      ),
    );
    return FadeTransition(
      opacity: avance,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .035),
          end: Offset.zero,
        ).animate(avance),
        child: widget.child,
      ),
    );
  }
}
