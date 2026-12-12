import 'package:material_ui/material_ui.dart';

class BarraResultado extends StatelessWidget {
  const BarraResultado({
    super.key,
    required this.copiar,
    required this.exportar,
    required this.exportando,
    required this.otro,
    this.volverAPlanes = false,
  });
  final bool volverAPlanes;
  final VoidCallback copiar, exportar, otro;
  final bool exportando;

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final compacto = ancho < MediaQuery.textScalerOf(context).scale(368);
    Widget accion(IconData icono, String texto, VoidCallback? pulsar) {
      return TextButton(
        onPressed: pulsar,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          textStyle: Theme.of(context).textTheme.labelMedium,
        ),
        child: Flex(
          direction: compacto ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: compacto ? 2 : 6,
          children: [
            Icon(icono, size: 19),
            Text(texto, textAlign: TextAlign.center),
          ],
        ),
      );
    }

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: accion(Icons.copy_rounded, 'Copiar', copiar),
              ),
              Expanded(
                flex: 3,
                child: Semantics(
                  liveRegion: exportando,
                  label: exportando ? 'Exportando PDF' : null,
                  child: accion(
                    exportando
                        ? Icons.hourglass_top_rounded
                        : Icons.picture_as_pdf_rounded,
                    'PDF',
                    exportando ? null : exportar,
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: volverAPlanes
                    ? accion(Icons.arrow_back_rounded, 'Ver planes', otro)
                    : accion(Icons.refresh_rounded, 'Generar otro', otro),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Deja libre la barra para poder exportar justo después de copiar.
void mostrarAvisoResultado(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(texto),
        duration: const Duration(milliseconds: 1800),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 100),
      ),
    );
}
