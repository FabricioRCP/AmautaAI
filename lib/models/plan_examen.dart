const dificultades = ['Básica', 'Intermedia', 'Avanzada'];

typedef ParametrosExamen = ({String dificultad, int preguntas, int minutos});

class PlanGrado {
  const PlanGrado({
    required this.nivel,
    required this.grado,
    required this.ciclo,
    required this.curso,
    required this.tema,
    required this.sugerencia,
    required this.motivo,
    this.ajuste,
  });

  final String nivel, grado, ciclo, curso, tema, motivo;
  final ParametrosExamen sugerencia;
  final ParametrosExamen? ajuste;

  ParametrosExamen get valores => ajuste ?? sugerencia;
  String get grupo => '$grado de ${nivel.toLowerCase()}';
  String get resumen =>
      '${valores.dificultad} · ${valores.preguntas} ${valores.preguntas == 1 ? "pregunta" : "preguntas"} · ${valores.minutos} min';
  String get descripcion => [
    '$grupo · Ciclo $ciclo',
    resumen,
    if (ajuste == null) motivo else 'Ajuste del docente',
  ].join('\n');
}

String textoDePlanes(String ugel, List<PlanGrado> planes) => [
  ugel,
  planes.first.curso,
  planes.first.tema,
  for (final plan in planes) ...['', plan.descripcion],
].join('\n');
