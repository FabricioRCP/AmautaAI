import 'package:material_ui/material_ui.dart';

import '../widgets/pagina.dart';
import '../models/aula.dart';
import '../models/perfil_ugel.dart';
import '../widgets/resumen_perfil.dart';

const modulos = [
  ('Exámenes', 'Preguntas y claves de respuesta', Icons.fact_check_rounded),
  (
    'Asesoría de temario',
    'Sugerencias para tu aula y tu comunidad',
    Icons.menu_book_rounded,
  ),
  (
    'Seguimiento de alumnos',
    'Notas, alertas y familias',
    Icons.insights_rounded,
  ),
];

class Inicio extends StatefulWidget {
  const Inicio({
    super.key,
    required this.ugel,
    required this.aula,
    required this.nuevoExamen,
    required this.perfil,
    required this.abrirModulo,
    required this.abrirEspacio,
  });
  final Aula aula;
  final VoidCallback nuevoExamen;
  final String ugel;
  final PerfilUgel perfil;
  final ValueChanged<int> abrirModulo;
  final VoidCallback abrirEspacio;
  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> with SingleTickerProviderStateMixin {
  late final entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 590),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      entrada.value = 1;
    } else if (entrada.isDismissed) {
      entrada.forward();
    }
  }

  @override
  void dispose() {
    entrada.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = tema.colorScheme;
    final acentos = [c.primary, c.secondary, c.tertiary];
    return ContenidoPagina([
      Portada('Buenos días, docente', widget.ugel),
      if (widget.perfil.aJson().isNotEmpty)
        AccesoPerfil(widget.perfil, alAbrir: widget.abrirEspacio),
      Text('Acciones rápidas', style: tema.textTheme.titleLarge),
      LayoutBuilder(
        builder: (context, area) {
          final ancho =
              area.maxWidth < 310 ||
                  MediaQuery.textScalerOf(context).scale(14) > 17
              ? area.maxWidth
              : (area.maxWidth - 8) / 2;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SizedBox(
                width: ancho,
                child: FilledButton.icon(
                  onPressed: widget.nuevoExamen,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Nuevo examen'),
                ),
              ),
              SizedBox(
                width: ancho,
                child: FilledButton.tonalIcon(
                  onPressed: () => widget.abrirModulo(2),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Asesoría'),
                ),
              ),
            ],
          );
        },
      ),
      _Resumen(entrada, widget.aula),
      Text('Herramientas', style: tema.textTheme.titleLarge),
      for (final (indice, modulo) in modulos.indexed)
        _Entrada(
          entrada: entrada,
          inicio: .12 * indice,
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: CircleAvatar(
                radius: 23,
                backgroundColor: acentos[indice].withValues(alpha: .12),
                foregroundColor: acentos[indice],
                child: Icon(modulo.$3),
              ),
              title: Text(modulo.$1),
              subtitle: Text(modulo.$2),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => widget.abrirModulo(indice + 1),
            ),
          ),
        ),
      OutlinedButton.icon(
        onPressed: widget.abrirEspacio,
        icon: const Icon(Icons.location_city_rounded),
        label: const Text('Espacio de la UGEL'),
      ),
    ]);
  }
}

class _Entrada extends StatelessWidget {
  const _Entrada({
    required this.entrada,
    required this.inicio,
    required this.child,
  });
  final Animation<double> entrada;
  final double inicio;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final curva = entrada.drive(
      CurveTween(curve: Interval(inicio, inicio + .65, curve: Curves.easeOut)),
    );
    return FadeTransition(
      opacity: curva,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .10),
          end: Offset.zero,
        ).animate(curva),
        child: child,
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen(this.entrada, this.aula);
  final Aula aula;
  final Animation<double> entrada;
  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cifras = [
      ('PDF', aula.cantidadPdf),
      ('Asesorías', aula.lista('asesorias').length),
      ('Alumnos', aula.lista('alumnos').length),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resumen', style: tema.textTheme.titleLarge),
            Text(
              'Guardado en esta UGEL',
              style: tema.textTheme.bodySmall!.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, area) {
                final ancho = area.maxWidth / 3;
                return Wrap(
                  runSpacing: 8,
                  children: [
                    for (final (etiqueta, total) in cifras)
                      SizedBox(
                        width:
                            ancho < MediaQuery.textScalerOf(context).scale(74)
                            ? area.maxWidth
                            : ancho,
                        child: Semantics(
                          label: '$total $etiqueta',
                          excludeSemantics: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AnimatedBuilder(
                                animation: entrada,
                                builder: (context, _) => Text(
                                  '${(entrada.value * total).round()}',
                                  style: tema.textTheme.headlineSmall!.copyWith(
                                    color: tema.colorScheme.secondary,
                                  ),
                                ),
                              ),
                              Text(etiqueta, style: tema.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
