import 'perfil_ugel.dart';
import 'ugel.dart';

List<String> temasUnicos(Iterable<String> temas) {
  final vistos = <String>{};
  return [
    for (final tema in temas.map((t) => t.trim()))
      if (tema.isNotEmpty && vistos.add(tema.toLowerCase())) tema,
  ];
}

/// Solo organiza lo declarado por el docente. No consulta servicios externos.
class BorradorPerfil {
  const BorradorPerfil(this.zona, this.estudiantes, this.refuerzos);
  final String zona, estudiantes;
  final List<String> refuerzos;

  factory BorradorPerfil.preparar(Ugel ugel, PerfilUgel p) {
    final ubicacion = '${ugel.nombre} · ${ugel.region}';
    final zona = p.zona.trim();
    final grupo = <String>[];
    if (p.total != null) {
      grupo.add(
        p.total == 1
            ? 'El grupo tiene un estudiante.'
            : 'El grupo tiene ${p.total} estudiantes.',
      );
    }
    if (p.edadMinima != null && p.edadMaxima != null) {
      grupo.add(
        p.edadMinima == p.edadMaxima
            ? 'La edad del grupo es de ${p.edadMinima} años.'
            : 'Las edades van de ${p.edadMinima} a ${p.edadMaxima} años.',
      );
    }
    if (p.lenguaCompleta.isNotEmpty &&
        p.lenguaCompleta != 'Otra' &&
        p.lenguaCompleta != 'Lengua amazónica') {
      grupo.add(
        'La lengua materna predominante es el ${p.lenguaCompleta.toLowerCase()}.',
      );
    }
    // Respetar una descripción que ya fue revisada. Solo completar la que falta.
    final descripcion = p.estudiantes.trim();
    return BorradorPerfil(
      zona.isEmpty || zona.startsWith(ubicacion) ? zona : '$ubicacion\n$zona',
      descripcion.isEmpty ? grupo.join(' ') : descripcion,
      temasUnicos([
        ...p.refuerzos,
        for (final area in p.logros.entries)
          if (area.value == 'Inicio' || area.value == 'Proceso') area.key,
      ]),
    );
  }
}
