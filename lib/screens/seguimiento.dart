import 'package:material_ui/material_ui.dart';

import '../data/alumnos.dart';
import '../widgets/transiciones.dart';
import '../widgets/pagina.dart';

Color _acento(Alumno alumno, ColorScheme c) => switch (alumno.estado) {
  'En riesgo' => c.error,
  'Destacado' => c.secondary,
  _ => c.tertiary,
};

class Seguimiento extends StatelessWidget {
  const Seguimiento(this.ugel, {super.key});
  final String ugel;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    final promedio =
        alumnos.fold(0.0, (total, a) => total + a.promedio) / alumnos.length;
    final enRiesgo = alumnos.where((a) => a.estado == 'En riesgo').length;
    return ContenidoPagina([
      Portada('Avance del salón', ugel),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Resumen del salón', style: t.textTheme.titleLarge),
              const Text('Datos de demostración'),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final (titulo, valor, sufijo, color) in [
                    ('Promedio', promedio.round(), ' %', c.secondary),
                    ('Alumnos', alumnos.length, '', c.onSurface),
                    ('En riesgo', enRiesgo, '', c.error),
                  ])
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: valor.toDouble()),
                          duration: tiempo(context, 380),
                          builder: (context, v, _) => Text(
                            '${v.round()}$sufijo',
                            style: t.textTheme.headlineSmall!.copyWith(
                              color: color,
                            ),
                          ),
                        ),
                        Text(titulo, style: t.textTheme.bodySmall),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      Text('Alumnos', style: t.textTheme.titleLarge),
      for (final a in alumnos)
        _Ficha(
          a,
          () => Navigator.push(
            context,
            rutaSuave(context, (_) => _Detalle(a, ugel)),
          ),
        ),
    ]);
  }
}

class _Ficha extends StatelessWidget {
  const _Ficha(this.alumno, this.abrir);
  final Alumno alumno;
  final VoidCallback abrir;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), color = _acento(alumno, t.colorScheme);
    return Semantics(
      button: true,
      label: '${alumno.nombre}, ${alumno.estado}, ${alumno.promedio.round()} %',
      onTap: abrir,
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: abrir,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _Avatar(alumno),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(alumno.nombre, style: t.textTheme.titleMedium),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _Etiqueta(alumno),
                          Text('${alumno.promedio.round()} %'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _Barra(alumno.promedio, color),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.alumno);
  final Alumno alumno;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), color = _acento(alumno, t.colorScheme);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
        child: Text(
          alumno.estado,
          style: t.textTheme.labelMedium!.copyWith(color: color),
        ),
      ),
    );
  }
}

class _Barra extends StatelessWidget {
  const _Barra(this.valor, this.color);
  final double valor;
  final Color color;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    duration: tiempo(context, 350),
    tween: Tween(begin: 0, end: valor / 100),
    builder: (context, v, _) => LinearProgressIndicator(
      value: v,
      minHeight: 7,
      color: color,
      backgroundColor: color.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(6),
    ),
  );
}

class _Detalle extends StatelessWidget {
  const _Detalle(this.alumno, this.ugel);
  final Alumno alumno;
  final String ugel;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Pagina('Avance individual', [
      Portada(alumno.nombre, ugel, icono: _Avatar(alumno, ampliado: true)),
      const Text('Datos de demostración'),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Etiqueta(alumno),
              const SizedBox(height: 8),
              Text(
                'Promedio de ${alumno.promedio.round()} %',
                style: t.textTheme.titleLarge,
              ),
              Text(
                'El curso con menor avance es ${alumno.prioridad.key} (${alumno.prioridad.value} %).',
              ),
            ],
          ),
        ),
      ),
      Text('Avance por curso', style: t.textTheme.titleLarge),
      for (final a in alumno.avances.entries)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(a.key, style: t.textTheme.titleMedium),
                    ),
                    Text('${a.value} %'),
                  ],
                ),
                const SizedBox(height: 8),
                _Barra(a.value.toDouble(), t.colorScheme.secondary),
              ],
            ),
          ),
        ),
    ]);
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar(this.alumno, {this.ampliado = false});
  final Alumno alumno;
  final bool ampliado;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final acento = _acento(alumno, c);
    return Hero(
      tag: alumno,
      child: CircleAvatar(
        radius: ampliado ? 27 : 21,
        backgroundColor: Color.alphaBlend(
          acento.withValues(alpha: .12),
          c.surfaceContainerLow,
        ),
        foregroundColor: acento,
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(alumno.iniciales)),
      ),
    );
  }
}
