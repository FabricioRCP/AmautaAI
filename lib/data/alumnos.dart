// Nombres, porcentajes y cursos creados para la demostración.
class Alumno {
  const Alumno(this.nombre, this.avances);
  final String nombre;
  final Map<String, int> avances;
  String get iniciales => nombre.split(' ').map((p) => p[0]).join();
  double get promedio =>
      avances.values.reduce((a, b) => a + b) / avances.length;
  String get estado => promedio < 60
      ? 'En riesgo'
      : promedio >= 85
      ? 'Destacado'
      : 'Regular';
  MapEntry<String, int> get prioridad =>
      avances.entries.reduce((a, b) => a.value <= b.value ? a : b);
}

const alumnos = [
  Alumno('Lila Nube', {
    'Matemática': 92,
    'Comunicación': 88,
    'Ciencia y Tecnología': 90,
  }),
  Alumno('Milo Brisa', {
    'Matemática': 48,
    'Comunicación': 64,
    'Ciencia y Tecnología': 59,
  }),
  Alumno('Alba Río', {
    'Matemática': 78,
    'Comunicación': 80,
    'Ciencia y Tecnología': 73,
  }),
  Alumno('Teo Cumbre', {
    'Matemática': 89,
    'Comunicación': 86,
    'Ciencia y Tecnología': 92,
  }),
  Alumno('Vera Luna', {
    'Matemática': 74,
    'Comunicación': 69,
    'Ciencia y Tecnología': 79,
  }),
  Alumno('Nilo Valle', {
    'Matemática': 60,
    'Comunicación': 49,
    'Ciencia y Tecnología': 56,
  }),
  Alumno('Iris Sol', {
    'Matemática': 85,
    'Comunicación': 94,
    'Ciencia y Tecnología': 91,
  }),
  Alumno('Leo Sauce', {
    'Matemática': 66,
    'Comunicación': 71,
    'Ciencia y Tecnología': 69,
  }),
];
