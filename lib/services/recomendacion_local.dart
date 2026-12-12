import 'dart:math' as math;

import '../data/grados.dart';
import '../models/perfil_ugel.dart';
import '../models/plan_examen.dart';

// Valores editables de partida para planificar una sesión, no normas del MINEDU.
const _bases = <String, List<({int cantidad, int minutos})>>{
  'Inicial': [(cantidad: 3, minutos: 15), (cantidad: 4, minutos: 20)],
  'Primaria': [
    (cantidad: 5, minutos: 20),
    (cantidad: 6, minutos: 25),
    (cantidad: 8, minutos: 30),
    (cantidad: 10, minutos: 35),
    (cantidad: 11, minutos: 40),
    (cantidad: 12, minutos: 45),
  ],
  'Secundaria': [
    (cantidad: 10, minutos: 40),
    (cantidad: 11, minutos: 45),
    (cantidad: 12, minutos: 50),
    (cantidad: 13, minutos: 55),
    (cantidad: 15, minutos: 60),
  ],
};

String _normalizar(String texto) => texto
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ú', 'u')
    .replaceAll(RegExp('[^a-z0-9ñ]+'), ' ')
    .trim();

bool _porReforzar(List<String> etiquetas, String tema, String curso) {
  final texto = ' ${_normalizar(tema)} ';
  return etiquetas.any((e) {
    final tag = _normalizar(e);
    return tag.isNotEmpty &&
        (tag == _normalizar(curso) || texto.contains(' $tag '));
  });
}

List<PlanGrado> recomendarPorGrado({
  required String nivel,
  required Iterable<String> grados,
  required String curso,
  required String tema,
  required PerfilUgel perfil,
  Map<String, ParametrosExamen> ajustes = const {},
}) {
  if (tema.trim().isEmpty || curso.isEmpty) return [];
  final orden = gradosParaExamen[nivel]!;
  final seleccion = orden.where(grados.contains).toList();
  final rotacion =
      seleccion.length > 1 &&
      (perfil.tipo == 'Multigrado' || perfil.tipo == 'Unidocente');
  final refuerzo = _porReforzar(perfil.refuerzos, tema, curso);
  final logro = perfil.logros[curso];
  final actividadPractica = const {
    'Psicomotriz',
    'Educación Física',
    'Arte y Cultura',
  }.contains(curso);
  final lectura =
      curso == 'Comunicación' &&
      _normalizar(tema).contains('comprension lectora');
  final planes = <PlanGrado>[];
  for (final grado in seleccion) {
    final ciclo = ciclosPorNivel[nivel]!.entries
        .firstWhere((e) => e.value.contains(grado))
        .key;
    final base = _bases[nivel]![orden.indexOf(grado)];
    final oral = ciclo == 'II' || ciclo == 'III';
    final guiado =
        oral || (perfil.edadMaxima != null && perfil.edadMaxima! <= 7);
    final apoyo = logro == 'Inicio' || refuerzo;
    final dificultad = guiado || apoyo
        ? 'Básica'
        : logro == 'Logro esperado'
        ? 'Avanzada'
        : 'Intermedia';
    final motivos = <String>[];
    var cantidad = base.cantidad;
    if (guiado) motivos.add('dar las consignas en voz alta');
    if (actividadPractica || lectura) {
      cantidad = (cantidad * .75).ceil();
      motivos.add(
        lectura
            ? 'leer el texto antes de responder'
            : 'realizar y observar las actividades',
      );
    }
    if (apoyo) {
      cantidad -= 1;
      motivos.add(
        refuerzo
            ? 'reforzar el tema señalado en el perfil'
            : 'repasar el área desde el nivel de inicio',
      );
    } else if (logro == 'Logro esperado' && !guiado) {
      motivos.add('plantear un reto tras alcanzar el logro esperado');
    } else if (logro == 'Proceso' && !guiado) {
      motivos.add('consolidar los aprendizajes en proceso');
    }
    if (rotacion) {
      cantidad -= 1;
      motivos.add('alternar la atención entre grados');
    }
    // Un tiempo corto reduce la cantidad, sin superar el tiempo disponible.
    final minutos = math.min(perfil.minutos ?? base.minutos, base.minutos);
    if (minutos < base.minutos) {
      cantidad = (cantidad * minutos / base.minutos).floor();
      motivos.add('respetar los $minutos min disponibles');
    }
    cantidad = math.max(1, cantidad);
    final String razon;
    if (motivos.isEmpty) {
      final porPregunta = (minutos / cantidad).round();
      razon =
          'El tiempo permite dedicar unos $porPregunta minutos a leer, resolver y revisar cada pregunta.';
    } else {
      final finalidad = motivos.length == 1
          ? motivos.first
          : '${motivos.take(motivos.length - 1).join(", ")} y ${motivos.last}';
      razon = 'Este plan deja tiempo para $finalidad.';
    }
    planes.add(
      PlanGrado(
        nivel: nivel,
        grado: grado,
        ciclo: ciclo,
        curso: curso,
        tema: tema.trim(),
        sugerencia: (
          dificultad: dificultad,
          preguntas: cantidad,
          minutos: minutos,
        ),
        motivo: razon,
        ajuste: ajustes[grado],
      ),
    );
  }
  return planes;
}
