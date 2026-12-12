import 'package:material_ui/material_ui.dart';

import '../models/perfil_ugel.dart';
import '../models/ugel.dart';
import '../theme/tema.dart';
import 'paisaje.dart';
import 'panel_perfil.dart';
import 'transiciones.dart';

class CabeceraPerfil extends StatelessWidget {
  const CabeceraPerfil(this.ugel, this.perfil, {super.key});
  final Ugel ugel;
  final PerfilUgel perfil;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bosque, pino],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Hero(
                      tag: 'espacio-ugel',
                      child: Icon(
                        Icons.location_city_rounded,
                        color: oro,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        ugel.nombre,
                        style: textos.headlineSmall!.copyWith(color: crema),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${ugel.dre} · ${ugel.id}',
                  style: textos.bodyMedium!.copyWith(color: crema),
                ),
                const SizedBox(height: 18),
                Text(
                  'Perfil completo al ${perfil.porcentaje} %',
                  style: textos.titleMedium!.copyWith(color: crema),
                ),
                const SizedBox(height: 8),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: perfil.completos / perfil.avances.length),
                  duration: tiempo(context),
                  builder: (_, valor, _) => LinearProgressIndicator(
                    value: valor,
                    color: oro,
                    backgroundColor: ladera,
                    borderRadius: BorderRadius.circular(8),
                    minHeight: 7,
                  ),
                ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${perfil.completos} de ${perfil.avances.length} apartados',
                      style: textos.bodyMedium!.copyWith(color: crema),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: oro,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      onPressed: () => mostrarResumenPerfil(context, perfil),
                      child: const Text('Ver resumen'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 48, child: CustomPaint(painter: Paisaje())),
        ],
      ),
    );
  }
}

class AccesoPerfil extends StatelessWidget {
  const AccesoPerfil(this.perfil, {super.key, this.alAbrir});
  final PerfilUgel perfil;
  final VoidCallback? alAbrir;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final datos = [
      '${perfil.porcentaje} % completo',
      if (perfil.total != null) '${perfil.total} estudiantes',
      if (perfil.minutos != null) '${perfil.minutos} min',
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      color: c.secondaryContainer,
      elevation: 0,
      child: ListTile(
        leading: Icon(
          Icons.location_city_rounded,
          color: c.onSecondaryContainer,
        ),
        textColor: c.onSecondaryContainer,
        title: Text(
          alAbrir == null
              ? 'Ver perfil de la UGEL'
              : 'Personalizado con datos de tu UGEL',
        ),
        subtitle: Text(datos.join(' · ')),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: alAbrir ?? () => mostrarResumenPerfil(context, perfil),
      ),
    );
  }
}

Map<String, String> _resumen(PerfilUgel p) {
  final recursos = {
    'Internet': p.internet,
    'Electricidad': p.electricidad,
    'Impresora o fotocopiadora': p.impresora,
  };
  return {
    if (p.zona.trim().isNotEmpty) 'Zona': p.zona.trim(),
    if (p.estudiantes.trim().isNotEmpty) 'Estudiantes': p.estudiantes.trim(),
    if (p.total != null || p.porNivel.isNotEmpty)
      'Matrícula': [
        if (p.total != null) 'Total · ${p.total}',
        for (final n in p.porNivel.entries) '${n.key} · ${n.value}',
      ].join('\n'),
    if (p.edadMinima != null || p.edadMaxima != null)
      'Edades': [
        if (p.edadMinima != null) 'Mínima de ${p.edadMinima} años',
        if (p.edadMaxima != null) 'Máxima de ${p.edadMaxima} años',
      ].join(' · '),
    if (p.gradosElegidos.isNotEmpty)
      'Ciclos y grados': p.gradosElegidos.join('\n'),
    if (p.tipo.isNotEmpty) 'Institución': p.tipo,
    if (p.lengua.isNotEmpty) 'Lengua materna': p.lenguaCompleta,
    if (p.bilingue != null)
      'Educación intercultural bilingüe': p.bilingue! ? 'Sí' : 'No',
    if (recursos.values.any((e) => e != null))
      'Recursos': [
        for (final r in recursos.entries)
          if (r.value != null) '${r.key} · ${r.value! ? "Sí" : "No"}',
      ].join('\n'),
    if (p.refuerzos.isNotEmpty) 'Por reforzar': p.refuerzos.join(' · '),
    if (p.pendienteEvaluar) 'Nivel de logro': 'Pendiente de evaluar',
    if (p.logros.isNotEmpty)
      'Logros por área': p.logros.entries
          .map((e) => '${e.key} · ${e.value}')
          .join('\n'),
    if (p.fuentes.trim().isNotEmpty) 'Fuentes y documentos': p.fuentes.trim(),
    if (p.minutos != null) 'Tiempo de evaluación': '${p.minutos} min',
  };
}

void mostrarResumenPerfil(BuildContext context, PerfilUgel perfil) {
  final campos = _resumen(perfil);
  final tema = Theme.of(context);
  mostrarPanelPerfil<void>(context, 'Resumen del perfil', [
    if (campos.isEmpty) const Text('Completa un apartado para verlo aquí.'),
    for (final campo in campos.entries) ...[
      Text(
        campo.key,
        style: tema.textTheme.titleMedium!.copyWith(
          color: tema.colorScheme.secondary,
        ),
      ),
      const SizedBox(height: 4),
      Text(campo.value, style: tema.textTheme.bodyLarge),
      const SizedBox(height: 18),
    ],
  ]);
}
