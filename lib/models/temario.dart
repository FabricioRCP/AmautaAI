class Semana {
  const Semana(this.numero, this.contenido, this.actividad);
  final int numero;
  final String contenido, actividad;
}

class Unidad {
  const Unidad(this.titulo, this.competencia, this.semanas);
  final String titulo, competencia;
  final List<Semana> semanas;
}

class Temario {
  const Temario(this.titulo, this.curso, this.grado, this.unidades);
  final String titulo, curso, grado;
  final List<Unidad> unidades;
  int get semanas => unidades.fold(0, (s, u) => s + u.semanas.length);
  String get duracion => semanas == 1 ? '1 semana' : '$semanas semanas';

  factory Temario.leer(
    dynamic dato, {
    required String curso,
    required String grado,
    required int semanas,
  }) {
    String texto(dynamic valor) {
      if (valor is String && valor.trim().isNotEmpty) return valor.trim();
      throw const FormatException('Falta texto en el temario.');
    }

    if (dato is! Map || dato['unidades'] is! List) {
      throw const FormatException('Faltan unidades.');
    }
    final unidades = <Unidad>[];
    int siguiente = 1;
    for (final unidad in dato['unidades']) {
      if (unidad is! Map ||
          unidad['semanas'] is! List ||
          unidad['semanas'].isEmpty) {
        throw const FormatException('Unidad sin semanas.');
      }
      final lista = <Semana>[];
      for (final semana in unidad['semanas']) {
        if (semana is! Map ||
            semana['numero'] is! int ||
            semana['numero'] != siguiente) {
          throw const FormatException('Semanas fuera de orden.');
        }
        lista.add(
          Semana(
            siguiente++,
            texto(semana['contenido']),
            texto(semana['actividad']),
          ),
        );
      }
      unidades.add(
        Unidad(texto(unidad['titulo']), texto(unidad['competencia']), lista),
      );
    }
    if (siguiente - 1 != semanas || unidades.isEmpty) {
      throw const FormatException('Duración incorrecta.');
    }
    return Temario(texto(dato['titulo']), curso, grado, unidades);
  }

  String paraCopiar(String ugel) => [
    titulo,
    '$ugel · $curso · $grado · $duracion',
    for (final (i, u) in unidades.indexed) ...[
      '',
      'Unidad ${i + 1} · ${u.titulo}',
      'Competencia: ${u.competencia}',
      for (final s in u.semanas) ...[
        'Semana ${s.numero} · ${s.contenido}',
        'Actividad: ${s.actividad}',
      ],
    ],
  ].join('\n');
}
