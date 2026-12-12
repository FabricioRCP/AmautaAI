import '../models/plan_examen.dart';
import '../models/aula.dart';
import 'practica_feria.dart';
import 'lecturas.dart';

typedef Reactivo = ({
  String texto,
  Map<String, String> opciones,
  String solucion,
});

const _acciones = [
  (
    'Describe con tus palabras qué sabes sobre',
    'Explica la idea principal con palabras propias.',
  ),
  (
    'Da un ejemplo de tu comunidad relacionado con',
    'Presenta un ejemplo concreto y explica la relación.',
  ),
  (
    'Compara dos ejemplos distintos de',
    'Identifica una coincidencia y una diferencia pertinente.',
  ),
  (
    'Dibuja un esquema que ayude a entender',
    'Ordena las ideas y muestra sus relaciones.',
  ),
  (
    'Propón una pregunta para investigar',
    'Plantea una pregunta clara que pueda investigarse.',
  ),
  (
    'Explica dos pasos para aprender más sobre',
    'Propone dos acciones viables en orden lógico.',
  ),
  (
    '¿Qué error podría cometer alguien al estudiar',
    'Reconoce un error y plantea cómo corregirlo.',
  ),
  (
    'Propón una actividad en equipo para comprender',
    'Describe los pasos y cómo se repartirían las tareas.',
  ),
  (
    'Menciona una fuente que consultarías para saber más sobre',
    'Identifica una fuente pertinente y justifica su elección.',
  ),
  (
    'Resume en una oración lo más importante sobre',
    'Sintetiza una idea esencial de forma comprensible.',
  ),
];
const _porArea = {
  'Comunicación': (
    'Redacta un mensaje breve para tu comunidad sobre',
    'Emplea palabras comprensibles y adapta el mensaje al destinatario.',
  ),
  'Matemática': (
    'Inventa y resuelve un problema relacionado con',
    'Explica los datos, la operación y la respuesta.',
  ),
  'Ciencia y Tecnología': (
    '¿Cómo comprobarías una idea sobre',
    'Distingue la observación de la conclusión y menciona la evidencia.',
  ),
  'Ciencias Sociales': (
    'Describe un cambio en tu localidad relacionado con',
    'Compara el pasado con el presente y menciona una fuente.',
  ),
  'Personal Social': (
    'Propón un acuerdo de aula relacionado con',
    'Justifica cómo el acuerdo beneficia al grupo.',
  ),
  'Arte y Cultura': (
    'Representa con un dibujo una idea sobre',
    'Explica la elección de los colores y las formas.',
  ),
  'Educación Física': (
    'Propón un juego en grupo relacionado con',
    'Describe las reglas y cómo cuidar al grupo.',
  ),
  'Educación para el Trabajo': (
    'Diseña una solución sencilla para una necesidad relacionada con',
    'Identifica al usuario, la necesidad y los recursos.',
  ),
  'Desarrollo Personal, Ciudadanía y Cívica': (
    'Explica cómo llegarías a un acuerdo sobre',
    'Propone diálogo y respeto por opiniones diferentes.',
  ),
  'Educación Religiosa': (
    'Da un ejemplo de ayuda a los demás relacionado con',
    'Explica el valor de la acción con respeto por las creencias.',
  ),
  'Inglés como lengua extranjera': (
    'Escribe dos frases en inglés sobre',
    'Utiliza vocabulario pertinente en dos frases comprensibles.',
  ),
  'Castellano como segunda lengua': (
    'Cuenta en castellano una experiencia sobre',
    'Comunica una experiencia personal de manera comprensible.',
  ),
};

List<Reactivo> preguntasPara(PlanGrado plan, List<Registro> propias) {
  final n = plan.valores.preguntas;
  final feria = admitePractica(plan) ? practicaFeria(plan) : null;
  final inicial = plan.nivel == 'Inicial';
  final oral = inicial || plan.ciclo == 'III';
  final acciones = [?_porArea[plan.curso], ..._acciones];
  final salida = <Reactivo>[];
  final extras = propias.where((r) => r['grado'] == plan.grado).toList();
  for (var i = 0; i < n; i++) {
    if (i < extras.length) {
      salida.add((
        texto: extras[i]['texto'] as String,
        opciones: <String, String>{},
        solucion: extras[i]['criterio'] as String,
      ));
      continue;
    }
    if (feria != null) {
      final q = feria.preguntas[i];
      salida.add((
        texto: q.enunciado,
        opciones: q.alternativas,
        solucion: '${q.correcta} · ${q.justificacion}',
      ));
      continue;
    }
    final j = i - extras.length;
    final tema = plan.tema;
    if (esLectura(plan)) {
      final (texto, criterio) = comprension(plan, j);
      salida.add((
        texto: texto,
        opciones: <String, String>{},
        solucion: criterio,
      ));
      continue;
    }
    if (plan.curso == 'Matemática' &&
        oral &&
        [
          'Contamos semillas',
          'Conteo de semillas',
          'Sumas en la feria local',
        ].contains(tema)) {
      final a = 2 + (j + int.parse(plan.grado[0])) % (inicial ? 4 : 8);
      final b = 1 + j % 5;
      final objeto = [
        'semillas',
        'piedritas',
        'hojas',
        'flores',
        'tapitas',
        'papas',
      ][j ~/ 5];
      final suma = tema.startsWith('Sumas');
      salida.add((
        texto: suma
            ? 'En la feria hay $a $objeto. Llegan $b más. ¿Cuántas hay ahora?'
            : '${j.isEven ? "Dibuja" : "Agrupa"} $a $objeto. Cuenta en voz alta.',
        opciones: <String, String>{},
        solucion: suma
            ? '$a + $b = ${a + b}.'
            : 'Observar si cuenta una vez cada elemento y obtiene $a.',
      ));
      continue;
    }
    if (oral) {
      final verbo = [
        'Dibuja',
        'Señala en tu dibujo',
        'Representa con gestos',
        'Cuenta en voz alta',
        'Modela con tus manos',
        'Imita',
        'Nombra',
        'Elige y muestra',
        'Traza',
        'Muestra con objetos',
      ][j % 10];
      final lugar = ['en tu casa', 'en tu escuela', 'en la feria'][j ~/ 10];
      final detalle = plan.curso == 'Matemática'
          ? 'un grupo de ${2 + j % 6} objetos'
          : 'un ejemplo';
      salida.add((
        texto: '$verbo $detalle $lugar. Tema del día · $tema.',
        opciones: <String, String>{},
        solucion:
            'Observar si representa $detalle y lo relaciona con el tema. Aceptar respuestas orales o gestuales.',
      ));
      continue;
    }
    final (inicio, criterio) = acciones[j % acciones.length];
    final cierre = inicio.startsWith('¿') ? '?' : '.';
    final ambito = [
      '',
      ' Piensa en una situación de tu escuela.',
      ' Usa una situación de la feria de tu comunidad.',
    ][j ~/ acciones.length];
    final extra = switch (plan.valores.dificultad) {
      'Avanzada' => ' Justifica con dos evidencias.',
      'Intermedia' => ' Explica tu respuesta.',
      _ => '',
    };
    salida.add((
      texto: '$inicio «$tema»$cierre$ambito$extra',
      opciones: <String, String>{},
      solucion: criterio,
    ));
  }
  return salida;
}
