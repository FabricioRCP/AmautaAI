import '../models/plan_examen.dart';

bool esLectura(PlanGrado p) =>
    p.curso == 'Comunicación' &&
    p.nivel != 'Inicial' &&
    p.tema.toLowerCase() == 'comprensión lectora';

// Relatos originales con preguntas literales, inferenciales y de opinión.
const lecturas = [
  (
    'La acequia del huerto',
    'Al llegar a la escuela, Luz vio que las hojas de las habas estaban caídas. El suelo seguía seco, aunque la noche anterior había llovido. Siguió la acequia hasta una curva y encontró una rama que desviaba el agua hacia el camino. Con ayuda de su maestra retiró la rama. El agua volvió a correr entre las plantas. Al día siguiente, Luz propuso que cada grupo revisara la acequia una vez por semana.',
    'Luz',
    'una rama',
    'el huerto',
    'revisar la acequia cada semana',
    'el agua no podía llegar a las plantas',
  ),
  (
    'Un puesto diferente',
    'En la feria, Darío notó que varias personas miraban sus tejidos y se iban. Una señora le explicó que no sabía cuánto costaban. Darío escribió el precio de cada pieza en una tarjeta y colocó los avisos junto a los tejidos. Por la tarde, la gente se detenía a comparar los precios. Al cerrar el puesto, decidió guardar las tarjetas para la próxima feria.',
    'Darío',
    'una tarjeta',
    'la feria',
    'guardar las tarjetas para la próxima feria',
    'faltaba información sobre los precios',
  ),
  (
    'La biblioteca viajera',
    'Rosa llevaba cuentos a la comunidad vecina los viernes. En el camino, el polvo entraba por una abertura de su bolsa. Una tarde llegó con las páginas sucias. Su abuelo le dio una caja con tapa y Rosa acomodó dentro los libros. El viernes siguiente, los cuentos llegaron limpios. Desde entonces decidió transportar los libros en la caja.',
    'Rosa',
    'una caja con tapa',
    'el camino entre comunidades',
    'llevar los libros en una caja',
    'el polvo ensuciaba las páginas',
  ),
];

(String, String) lecturaDe(PlanGrado p) {
  final indice =
      (int.parse(p.grado[0]) + (p.nivel == 'Secundaria' ? 1 : 0)) %
      lecturas.length;
  final l = lecturas[indice];
  return (l.$1, l.$2);
}

(String, String) comprension(PlanGrado p, int i) {
  final (_, _, persona, objeto, lugar, decision, problema) =
      lecturas[(int.parse(p.grado[0]) + (p.nivel == 'Secundaria' ? 1 : 0)) %
          lecturas.length];
  final preguntas = [
    (
      '¿Quién es el personaje principal? ¿Qué problema observa?',
      '$persona observa que $problema.',
    ),
    (
      '¿Dónde se desarrolla la historia? Menciona una pista del texto.',
      'Ubica la acción en $lugar y cita una pista del relato.',
    ),
    (
      '¿Qué importancia tiene $objeto en el relato?',
      'Relaciona el objeto con el problema o su solución.',
    ),
    ('¿Qué decidió hacer $persona al final?', 'Decidió $decision.'),
    (
      'Resume el relato en tres oraciones.',
      'Presenta el problema, la intervención y el desenlace.',
    ),
    (
      '¿Cómo sabes que la situación mejoró?',
      'Identifica un cambio observable en el texto.',
    ),
    (
      '¿Qué habría pasado si $persona no hubiera actuado?',
      'Predice una consecuencia coherente con el problema.',
    ),
    (
      '¿Qué otra solución propondrías?',
      'Explica una alternativa viable para resolver el problema.',
    ),
    (
      'Escribe otro título y explica tu elección.',
      'El título hace referencia a la idea central.',
    ),
    (
      '¿Qué enseñanza se puede aplicar en tu comunidad?',
      'Expresa una enseñanza y una aplicación concreta.',
    ),
  ];
  if (i < 10) return preguntas[i];
  final (pregunta, criterio) = preguntas[i % 10];
  return (
    i < 20
        ? 'Con un dibujo y una frase, responde. $pregunta'
        : 'Cita una parte del texto para responder. $pregunta',
    criterio,
  );
}
