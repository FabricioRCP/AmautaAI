import 'package:material_ui/material_ui.dart';

import 'transiciones.dart';

/// Un aviso breve con una acción visible para salir del estado vacío o de error.
class Aviso extends StatelessWidget {
  const Aviso({
    super.key,
    required this.icono,
    required this.titulo,
    required this.mensaje,
    this.error = false,
    this.accion,
    this.alPulsar,
    this.pie,
  });
  final String titulo, mensaje;
  final IconData icono;
  final bool error;
  final String? accion;
  final VoidCallback? alPulsar;
  final Widget? pie;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = tema.colorScheme;
    final acento = error ? c.error : c.secondary;
    return EntradaSuave(
      child: Card(
        semanticContainer: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: acento.withValues(alpha: .10),
                    foregroundColor: acento,
                    child: Icon(icono),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      container: true,
                      child: Text(titulo, style: tema.textTheme.titleMedium),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                mensaje,
                style: tema.textTheme.bodyMedium!.copyWith(
                  color: c.onSurfaceVariant,
                ),
              ),
              if (accion != null)
                TextButton.icon(
                  onPressed: alPulsar,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text(accion!),
                ),
              ?pie,
            ],
          ),
        ),
      ),
    );
  }
}

class AvisoGeneracion extends StatelessWidget {
  const AvisoGeneracion({
    super.key,
    required this.error,
    required this.etiqueta,
    required this.abrirEjemplo,
    required this.reintentar,
  });
  final String? error;
  final String etiqueta;
  final VoidCallback abrirEjemplo, reintentar;
  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Aviso(
        titulo: 'La generación se interrumpió',
        mensaje: error!,
        icono: Icons.cloud_off_rounded,
        error: true,
        accion: 'Volver a intentar',
        alPulsar: reintentar,
        pie: TextButton(onPressed: abrirEjemplo, child: Text(etiqueta)),
      );
    }
    return Aviso(
      icono: Icons.key_rounded,
      titulo: 'Falta la clave de Gemini',
      mensaje: 'Puedes probar el ejemplo, copiarlo y descargarlo en PDF.',
      accion: etiqueta,
      alPulsar: abrirEjemplo,
      pie: ExpansionTile(
        shape: const Border(),
        tilePadding: EdgeInsets.zero,
        title: Text(
          'Cómo iniciar con clave',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        children: const [
          Text(
            'Para generar contenido, inicia Amauta con este comando en la terminal del proyecto.',
          ),
          SizedBox(height: 8),
          SelectableText(
            'flutter run -d chrome --dart-define=GEMINI_API_KEY=TU_CLAVE',
          ),
        ],
      ),
    );
  }
}
