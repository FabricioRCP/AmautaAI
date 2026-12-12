import '../models/aula.dart';
import 'areas_curriculares.dart';

const escala = ['C', 'B', 'A', 'AD'];
const tiposActividad = [
  'Tarea',
  'Examen',
  'Trabajo',
  'Proyecto',
  'Participación',
];
const criterioPromedio =
    'Orientación interna de Amauta. Se pondera cada actividad con su peso y se promedian por igual los cursos con evidencia. Se usa C = 1, B = 2, A = 3 y AD = 4, con redondeo al nivel más cercano. La alerta se activa si un curso queda en C. La evaluación oficial requiere revisar las evidencias por competencia.';

List<String> cursosAlumno(Registro a) => {
  ...areasParaGrados(a['nivel'], [
    a['grado'],
  ], castellanoComoSegundaLengua: a['segunda'] == true),
  ...List<String>.from(a['extras'] ?? []),
  ...notas(a).map((n) => n['curso'] as String),
}.toList();

List<Registro> notas(Registro alumno, [String? curso]) =>
    (alumno['notas'] as List? ?? [])
        .cast<Registro>()
        .where((r) => curso == null || r['curso'] == curso)
        .toList();
List<Registro> familia(Registro alumno) =>
    (alumno['familia'] as List? ?? []).cast<Registro>().toList();
int pesoTotal(Iterable<Registro> actividades) =>
    actividades.fold(0, (s, n) => s + (n['peso'] as int));

String porcentaje(int peso) => peso % 100 == 0
    ? '${peso ~/ 100} %'
    : '${(peso / 100).toStringAsFixed(2)} %';

double? valorCurso(Registro alumno, String curso) {
  final lista = notas(alumno, curso);
  final peso = pesoTotal(lista);
  if (peso == 0) return null;
  return lista.fold<int>(
        0,
        (s, n) => s + (escala.indexOf(n['nota']) + 1) * (n['peso'] as int),
      ) /
      peso;
}

String letra(double? valor) =>
    valor == null ? 'Sin notas' : escala[valor.round() - 1];
String promedioAlumno(Registro alumno) {
  final valores = cursosAlumno(alumno)
      .map((c) => valorCurso(alumno, c))
      .whereType<double>()
      .toList();
  return letra(
    valores.isEmpty ? null : valores.reduce((a, b) => a + b) / valores.length,
  );
}

List<String> alertas(Registro a) =>
    cursosAlumno(a)
        .where((curso) => letra(valorCurso(a, curso)) == 'C')
        .toList();
String estadoAlumno(Registro a) => notas(a).isEmpty
    ? 'Sin evaluar'
    : alertas(a).isNotEmpty
    ? 'En riesgo'
    : 'Sin alerta';

List<Registro> ejemplosClase() => [
  for (final (i, nombre) in ['Milo Brisa', 'Lila Nube', 'Alba Río'].indexed)
    {
      'id': 'demo-$i',
      'nombre': nombre,
      'nivel': 'Primaria',
      'grado': '4.º',
      'seccion': 'A',
      'segunda': false,
      'demo': true,
      'notas': <Registro>[
        for (final curso in ['Matemática', 'Comunicación'])
          for (final (j, tipo) in tiposActividad.take(3).indexed)
            {
              'id': '$curso-$j',
              'fecha': '${10 + j}/10/2026',
              'curso': curso,
              'tipo': tipo,
              'titulo': [
                'Ficha de inicio',
                'Evaluación de unidad',
                'Trabajo en equipo',
              ][j],
              'peso': [2000, 5000, 3000][j],
              'nota': i == 0 && curso == 'Matemática'
                  ? ['B', 'C', 'C'][j]
                  : i == 1
                  ? ['A', 'AD', 'AD'][j]
                  : ['B', 'A', 'B'][j],
            },
      ],
    },
];
