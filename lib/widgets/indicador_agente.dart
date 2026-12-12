import 'package:material_ui/material_ui.dart';

import 'pagina.dart';
import 'transiciones.dart';

class ProgresoGeneracion extends StatelessWidget {
  const ProgresoGeneracion({
    super.key,
    required this.titulo,
    required this.detalle,
    this.paso,
    this.ejemplo = false,
  });
  final String titulo, detalle;
  final int? paso;
  final bool ejemplo;

  static const examen = [
    ('Generador', 'Creando preguntas…', Icons.edit_note_rounded),
    (
      'Revisor',
      'Verificando contenido y respuestas…',
      Icons.fact_check_rounded,
    ),
    ('Adaptador', 'Ajustando al contexto de tu UGEL…', Icons.terrain_rounded),
  ];
  static const temario = [
    (
      'Planificador',
      'Organizando competencias, contenidos y actividades por semana…',
      Icons.menu_book_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    final agentes = paso == null ? temario : examen;
    final actual = paso ?? 0;
    final area = MediaQuery.sizeOf(context);
    final compacto = area.height < 710;
    // En teléfonos pequeños tienen prioridad las tres tarjetas.
    final ilustrar =
        area.height >= 760 &&
        area.width >= 370 &&
        MediaQuery.textScalerOf(context).scale(14) <= 15;
    return SafeArea(
      top: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, compacto ? 8 : 22, 20, 24),
        children: [
          if (ejemplo)
            Padding(
              padding: EdgeInsets.only(bottom: ilustrar ? 10 : 0),
              child: Text(
                'Datos de demostración',
                style: t.textTheme.labelLarge!.copyWith(color: c.primary),
              ),
            ),
          if (ilustrar)
            Portada(titulo, detalle, breve: true)
          else ...[
            Text(titulo, style: t.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              detalle,
              style: t.textTheme.bodyMedium!.copyWith(
                color: c.onSurfaceVariant,
              ),
            ),
          ],
          SizedBox(height: compacto ? 12 : 22),
          for (final (i, agente) in agentes.indexed) ...[
            if (i > 0)
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(left: 34),
                  width: 2,
                  height: compacto ? 10 : 18,
                  color: i <= actual ? c.secondary : c.outlineVariant,
                ),
              ),
            IndicadorAgente(
              agente: agente,
              activo: i == actual,
              terminado: i < actual,
            ),
          ],
          SizedBox(height: compacto ? 16 : 24),
          const _Esqueleto(),
        ],
      ),
    );
  }
}

class IndicadorAgente extends StatelessWidget {
  const IndicadorAgente({
    super.key,
    required this.agente,
    required this.activo,
    required this.terminado,
  });
  final (String, String, IconData) agente;
  final bool activo, terminado;
  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = tema.colorScheme;
    final (nombre, tarea, icono) = agente;
    final estado = activo
        ? tarea
        : terminado
        ? 'Completado'
        : 'En espera';
    final color = terminado
        ? c.secondary
        : activo
        ? c.primary
        : c.onSurfaceVariant;
    return Semantics(
      liveRegion: activo,
      child: AnimatedContainer(
        duration: tiempo(context),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: activo
              ? Color.alphaBlend(
                  c.primary.withValues(alpha: .07),
                  c.surfaceContainerLow,
                )
              : c.surfaceContainerLow,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: activo ? c.primary : c.outlineVariant),
          boxShadow: [
            if (activo)
              BoxShadow(
                color: c.primary.withValues(alpha: .10),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
          ],
        ),
        child: AnimatedSize(
          duration: tiempo(context),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topLeft,
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: terminado
                        ? c.secondary
                        : color.withValues(alpha: .12),
                    foregroundColor: terminado ? c.onSecondary : color,
                    child: AnimatedSwitcher(
                      duration: tiempo(context),
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: animation,
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: Icon(
                        terminado ? Icons.check_rounded : icono,
                        key: ValueKey(terminado),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Agente $nombre',
                          style: tema.textTheme.titleMedium,
                        ),
                        Text(
                          estado,
                          style: tema.textTheme.bodySmall!.copyWith(
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (activo) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: MediaQuery.disableAnimationsOf(context) ? 1 : null,
                  color: color,
                  backgroundColor: color.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(6),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// Las líneas anticipan el contenido sin simular un porcentaje de avance.
class _Esqueleto extends StatefulWidget {
  const _Esqueleto();
  @override
  State<_Esqueleto> createState() => _EsqueletoState();
}

class _EsqueletoState extends State<_Esqueleto>
    with SingleTickerProviderStateMixin {
  late final pulso = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      pulso.value = 1;
    } else if (!pulso.isAnimating) {
      pulso.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    pulso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: FadeTransition(
        opacity: Tween(begin: .35, end: .8).animate(pulso),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final ancho in [.58, .93, .74])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: FractionallySizedBox(
                  widthFactor: ancho,
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: c.outlineVariant,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
