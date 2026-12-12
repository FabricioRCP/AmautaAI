import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'transiciones.dart';

class AccionPrincipal extends StatefulWidget {
  const AccionPrincipal(
    this.etiqueta,
    this.icono, {
    super.key,
    this.alPulsar,
    this.confirmada = false,
    this.degradado = false,
  });
  final String etiqueta;
  final IconData icono;
  final VoidCallback? alPulsar;
  final bool confirmada, degradado;
  @override
  State<AccionPrincipal> createState() => _AccionPrincipalState();
}

class _AccionPrincipalState extends State<AccionPrincipal> {
  bool presionado = false;
  void presionar(bool valor) {
    if (presionado != valor) setState(() => presionado = valor);
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final usarDegradado = widget.degradado && widget.alPulsar != null;
    final fondo = widget.confirmada ? colores.secondary : colores.primary;
    return Listener(
      onPointerDown: widget.alPulsar == null ? null : (_) => presionar(true),
      onPointerUp: (_) => presionar(false),
      onPointerCancel: (_) => presionar(false),
      child: AnimatedScale(
        scale: presionado ? 0.97 : 1,
        duration: tiempo(context, 140),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: usarDegradado
                ? LinearGradient(
                    colors: [fondo, Color.lerp(fondo, colores.onPrimary, .08)!],
                  )
                : null,
          ),
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: usarDegradado ? Colors.transparent : fondo,
              foregroundColor: widget.confirmada ? colores.onSecondary : null,
            ),
            onPressed: widget.alPulsar == null
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    widget.alPulsar!();
                  },
            child: AnimatedSwitcher(
              duration: tiempo(context),
              child: Wrap(
                key: ValueKey(widget.etiqueta),
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                children: [Text(widget.etiqueta), Icon(widget.icono, size: 20)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
