import '../models/examen.dart';
import '../models/plan_examen.dart';
import 'temas_examen.dart';

// Práctica local para la demostración del formulario. No usa servicios externos.
bool admitePractica(PlanGrado plan) =>
    plan.nivel == 'Primaria' &&
    const ['3.º', '4.º', '5.º', '6.º'].contains(plan.grado) &&
    plan.curso == 'Matemática' &&
    plan.tema.toLowerCase() == temaFeria.toLowerCase();

const _puestos = [
  ('canastas', 'canasta', 'papas'),
  ('bolsas', 'bolsa', 'mandarinas'),
  ('cajas', 'caja', 'manzanas'),
  ('atados', 'atado', 'zanahorias'),
  ('paquetes', 'paquete', 'galletas'),
  ('bandejas', 'bandeja', 'panes'),
  ('ramos', 'ramo', 'flores'),
  ('sacos', 'saco', 'choclos'),
  ('frascos', 'frasco', 'aceitunas'),
  ('cajones', 'cajón', 'peras'),
];

Examen practicaFeria(PlanGrado plan) {
  if (!admitePractica(plan)) {
    throw ArgumentError('No hay práctica para este tema.');
  }
  final grado = int.parse(plan.grado[0]);
  final dificultad = dificultades.indexOf(plan.valores.dificultad);
  final preguntas = <Pregunta>[];
  for (var i = 0; i < plan.valores.preguntas; i++) {
    final (envases, envase, productos) =
        _puestos[(i + grado - 3) % _puestos.length];
    final fila = i ~/ _puestos.length;
    final grupos = 2 + (i + grado - 3 + fila) % (3 + dificultad * 2);
    final unidades =
        3 + (grado - 3) * (dificultad + 2) + (i * 3) % 5 + fila * 5;
    final producto = grupos * unidades;
    final venta = dificultad == 2 ? 2 + i % 3 : 0;
    final resultado = producto - venta;
    final cuantos = const {'panes', 'choclos'}.contains(productos)
        ? 'Cuántos'
        : 'Cuántas';
    final enunciado = switch (i % 5) {
      0 =>
        'Una familia lleva $grupos $envases a la feria. Cada $envase contiene $unidades $productos.',
      1 =>
        'En un puesto hay $unidades $productos por $envase. Se preparan $grupos $envases.',
      2 =>
        'Para la escuela se compran $grupos $envases. Hay $unidades $productos en cada $envase.',
      3 =>
        'En la feria, $grupos familias llevan $unidades $productos cada una.',
      _ =>
        'Una comerciante coloca $unidades $productos en cada $envase y llena $grupos $envases.',
    };
    final consigna = venta == 0
        ? '¿$cuantos $productos hay en total?'
        : 'Se apartan $venta $productos. ¿$cuantos $productos quedan?';
    final opciones = [
      resultado,
      resultado + grupos,
      resultado - grupos,
      resultado + 1,
    ];
    final indice = (i * 3 + grado + fila) % letras.length;
    final detalle = venta > 0
        ? 'Al apartar $venta, quedan $producto - $venta = $resultado $productos.'
        : 'Hay $resultado $productos.';
    preguntas.add(
      Pregunta(
        i + 1,
        '$enunciado $consigna',
        {
          for (var k = 0; k < letras.length; k++)
            letras[k]: opciones[(k - indice) % letras.length].toString(),
        },
        letras[indice],
        '$grupos × $unidades = $producto. $detalle',
      ),
    );
  }
  return Examen(plan.tema, plan.curso, plan.grupo, preguntas);
}
