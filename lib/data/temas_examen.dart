import 'areas_curriculares.dart';

const temaFeria = 'Multiplicación en la feria local';

// Ideas para iniciar la edición. El docente puede escribir cualquier otro tema.
const _inicial = {
  'Matemática': [
    'Contamos semillas',
    'Grande y pequeño',
    'Clasificación por color',
  ],
  'Comunicación': [
    'Escuchamos un cuento',
    'Rimas y sonidos',
    'Narramos con dibujos',
  ],
  'Personal Social': [
    'Mi familia',
    'Cuidamos el aula',
    'Compartimos los materiales',
  ],
  'Psicomotriz': [
    'Equilibrio al caminar',
    'Saltos y desplazamientos',
    'Movimientos con música',
  ],
  'Ciencia y Tecnología': [
    'Observamos las plantas',
    'Los animales de la comunidad',
    'Jugamos con agua',
  ],
  castellanoSegundaLengua: [
    'Escuchamos saludos',
    'Seguimos instrucciones orales',
    'Escuchamos una historia',
  ],
};

const _comunes = {
  'Comunicación': [
    'Comprensión lectora',
    'Relatos de la comunidad',
    'El texto instructivo',
  ],
  'Personal Social': [
    'Acuerdos de convivencia',
    'Historia de mi comunidad',
    'El trabajo en equipo',
  ],
  'Ciencia y Tecnología': [
    'El ciclo del agua',
    'La germinación',
    'Ecosistemas locales',
  ],
  'Arte y Cultura': [
    'Patrones en los tejidos',
    'Instrumentos de la región',
    'Colores del paisaje',
  ],
  'Educación Física': [
    'Juegos cooperativos',
    'Coordinación y equilibrio',
    'Hábitos saludables',
  ],
  'Educación Religiosa': [
    'La solidaridad',
    'El cuidado de la creación',
    'El respeto al prójimo',
  ],
  inglesLenguaExtranjera: [
    'Saludos y presentaciones',
    'La vida cotidiana',
    'Lugares de la comunidad',
  ],
  castellanoSegundaLengua: [
    'Diálogos en el mercado',
    'Descripciones orales',
    'Relatos bilingües',
  ],
};

const _secundaria = {
  'Matemática': [
    'Proporcionalidad en la feria',
    'Ecuaciones lineales',
    'Porcentajes',
  ],
  'Comunicación': [
    'Textos argumentativos',
    'Comprensión de crónicas',
    'Debate escolar',
  ],
  'Ciencias Sociales': [
    'Migraciones internas',
    'Fuentes históricas',
    'Economías regionales',
  ],
  'Desarrollo Personal, Ciudadanía y Cívica': [
    'Participación ciudadana',
    'Resolución de conflictos',
    'Diversidad cultural',
  ],
  'Ciencia y Tecnología': [
    'Energías renovables',
    'Conservación del suelo',
    'Cambios de estado',
  ],
  'Educación para el Trabajo': [
    'Costos de producción',
    'Emprendimiento local',
    'Diseño de un prototipo',
  ],
};

List<String> ideasDeTema(String nivel, List<String> grados, String curso) {
  if (nivel == 'Inicial') return _inicial[curso]!;
  if (nivel == 'Secundaria') return _secundaria[curso] ?? _comunes[curso]!;
  if (curso == 'Matemática') {
    if (grados.any((g) => g == '1.º' || g == '2.º')) {
      return const [
        'Conteo de semillas',
        'Sumas en la feria local',
        'Figuras geométricas',
      ];
    }
    return const [temaFeria, 'Fracciones en la cocina', 'Medidas de longitud'];
  }
  return _comunes[curso]!;
}
