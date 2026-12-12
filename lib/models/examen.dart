const letras = ['A', 'B', 'C', 'D'];

String _texto(dynamic valor) {
  if (valor is String && valor.trim().isNotEmpty) return valor.trim();
  throw const FormatException('Falta texto en el examen.');
}

class Pregunta {
  const Pregunta(
    this.numero,
    this.enunciado,
    this.alternativas,
    this.correcta,
    this.justificacion,
  );
  final int numero;
  final String enunciado, correcta, justificacion;
  final Map<String, String> alternativas;

  factory Pregunta.leer(dynamic dato, int numero) {
    if (dato is! Map ||
        dato['numero'] is! int ||
        dato['numero'] != numero ||
        !letras.contains(dato['correcta'])) {
      throw const FormatException('Número o clave inválidos.');
    }
    final opciones = dato['alternativas'];
    if (opciones is! Map || opciones.length != 4) {
      throw const FormatException('Se requieren cuatro alternativas.');
    }
    final alternativas = {
      for (final letra in letras) letra: _texto(opciones[letra]),
    };
    if (alternativas.values.map((s) => s.toLowerCase()).toSet().length != 4) {
      throw const FormatException('Alternativas repetidas.');
    }
    return Pregunta(
      numero,
      _texto(dato['enunciado']),
      alternativas,
      dato['correcta'],
      _texto(dato['justificacion']),
    );
  }
}

class Examen {
  const Examen(this.titulo, this.curso, this.grado, this.preguntas);
  final String titulo, curso, grado;
  final List<Pregunta> preguntas;

  factory Examen.leer(dynamic dato, int cantidad) {
    if (dato is! Map ||
        dato['preguntas'] is! List ||
        dato['preguntas'].length != cantidad) {
      throw const FormatException('Cantidad de preguntas incorrecta.');
    }
    final preguntas = [
      for (int i = 0; i < cantidad; i++)
        Pregunta.leer(dato['preguntas'][i], i + 1),
    ];
    if (preguntas.map((p) => p.enunciado.toLowerCase()).toSet().length !=
        cantidad) {
      throw const FormatException('Hay preguntas repetidas.');
    }
    return Examen(
      _texto(dato['titulo']),
      _texto(dato['curso']),
      _texto(dato['grado']),
      preguntas,
    );
  }

  String paraCopiar(String ugel, {required bool conClave}) => [
    titulo,
    '$ugel · $curso · $grado',
    '',
    for (final p in preguntas) ...[
      '${p.numero}. ${p.enunciado}',
      for (final a in p.alternativas.entries) '${a.key}. ${a.value}',
      '',
    ],
    if (conClave) ...[
      'Clave de respuestas',
      for (final p in preguntas)
        '${p.numero}. ${p.correcta} · ${p.justificacion}',
    ],
  ].join('\n');
}
