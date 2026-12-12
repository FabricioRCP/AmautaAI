import 'dart:math' as math;

import '../models/aula.dart';
import '../models/perfil_ugel.dart';
import '../models/plan_examen.dart';

// Regresión y clasificación k-NN. Los casos iniciales son ejemplos didácticos
// de diseño, no expedientes de alumnos ni estándares oficiales.
const _casos = [
  // logro, refuerzo, edad temprana, rotación, actividad larga, dificultad, proporción
  [0, 0, 0, 0, 0, 0, .85], [0, 1, 0, 0, 0, 0, .75], [0, 0, 1, 0, 0, 0, .8],
  [0, 1, 1, 1, 0, 0, .65], [0, 0, 0, 1, 1, 0, .65],
  [1, 0, 0, 0, 0, 1, 1], [1, 0, 0, 1, 0, 1, .9], [1, 0, 0, 0, 1, 1, .75],
  [1, 0, 0, 1, 1, 1, .65], [1, 1, 0, 0, 0, 0, .85], [1, 1, 0, 1, 0, 0, .75],
  [1, 0, 1, 0, 0, 0, 1], [1, 0, 1, 1, 0, 0, .8], [1, 0, 1, 0, 1, 0, .75],
  [1, 1, 1, 0, 0, 0, .75], [1, 1, 1, 1, 0, 0, .65],
  [2, 0, 0, 0, 0, 2, 1], [2, 0, 0, 1, 0, 2, .9], [2, 0, 0, 0, 1, 2, .8],
  [2, 1, 0, 0, 0, 1, .9], [2, 0, 1, 0, 0, 0, 1], [2, 1, 1, 0, 0, 0, .85],
];

List<num> _rasgos(PlanGrado p, PerfilUgel perfil, bool varios) {
  final logro = perfil.logros[p.curso];
  String normal(String t) => t
      .toLowerCase()
      .replaceAll('ó', 'o')
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ú', 'u')
      .trim();
  final refuerzo = perfil.refuerzos.any(
    (e) => normal(p.tema).contains(normal(e)) || normal(e) == normal(p.curso),
  );
  return [
    logro == 'Inicio'
        ? 0
        : logro == 'Logro esperado'
        ? 2
        : 1,
    refuerzo ? 1 : 0,
    ['II', 'III'].contains(p.ciclo) || (perfil.edadMaxima ?? 99) <= 7 ? 1 : 0,
    varios && ['Multigrado', 'Unidocente'].contains(perfil.tipo) ? 1 : 0,
    ['Arte y Cultura', 'Psicomotriz', 'Educación Física'].contains(p.curso) ||
            normal(p.tema).contains('comprension lectora')
        ? 1
        : 0,
  ];
}

Registro ejemploDocente(PlanGrado p, PerfilUgel perfil, bool varios) => {
  'grupo': p.grupo,
  'curso': p.curso,
  'rasgos': _rasgos(p, perfil, varios),
  'cantidad': p.valores.preguntas,
  'minutos': p.valores.minutos,
  'dificultad': p.valores.dificultad,
};

List<PlanGrado> recomendarConModelo(
  List<PlanGrado> base,
  PerfilUgel perfil,
  List<Registro> historial,
) {
  if (perfil.aJson().isEmpty && historial.isEmpty) return base;
  return [
    for (final p in base) _estimar(p, perfil, base.length > 1, historial),
  ];
}

PlanGrado _estimar(
  PlanGrado p,
  PerfilUgel perfil,
  bool varios,
  List<Registro> historial,
) {
  final x = _rasgos(p, perfil, varios);
  double distancia(List<num> v) {
    const pesos = [1.5, 1.4, 2.5, 1, 1];
    double d = 0;
    for (int i = 0; i < x.length; i++) {
      d += pesos[i] * math.pow(v[i] - x[i], 2);
    }
    return d;
  }

  // El tiempo máximo y los mínimos por edad se heredan del plan base.
  final actual = p.sugerencia;
  final vecinos = <({double d, int nivel, double cantidad, bool propio})>[];
  for (final caso in _casos) {
    vecinos.add((
      d: distancia(caso) + .1,
      nivel: caso[5].toInt(),
      cantidad: caso[6].toDouble() * actual.preguntas,
      propio: false,
    ));
  }
  for (final h in historial.where(
    (h) => h['grupo'] == p.grupo && h['curso'] == p.curso,
  )) {
    final d = distancia((h['rasgos'] as List).cast<num>());
    if (d <= 1) {
      vecinos.add((
        d: d + .025,
        nivel: dificultades.indexOf(h['dificultad']),
        cantidad: h['cantidad'] * actual.minutos / h['minutos'] as double,
        propio: true,
      ));
    }
  }
  vecinos.sort((a, b) => a.d.compareTo(b.d));
  final votos = [0.0, 0.0, 0.0];
  double suma = 0, total = 0;
  bool aprendido = false;
  for (final vecino in vecinos.take(3)) {
    final peso = 1 / vecino.d;
    votos[vecino.nivel] += peso;
    suma += peso * vecino.cantidad;
    total += peso;
    aprendido |= vecino.propio;
  }
  final recomendado = votos.indexOf(votos.reduce(math.max));
  final n = (suma / total).round().clamp(1, 30);
  return PlanGrado(
    nivel: p.nivel,
    grado: p.grado,
    ciclo: p.ciclo,
    curso: p.curso,
    tema: p.tema,
    sugerencia: (
      preguntas: n,
      minutos: actual.minutos,
      dificultad: dificultades[recomendado],
    ),
    motivo: aprendido
        ? 'La propuesta incorpora tus ajustes anteriores para este curso y grado.'
        : p.motivo,
    ajuste: p.ajuste,
  );
}
