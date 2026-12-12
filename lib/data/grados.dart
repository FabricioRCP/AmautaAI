// CNEB, tabla 4. El ciclo II comienza a los 3 años.
const ciclosPorNivel = {
  'Inicial': {
    'II': ['3 años', '4 años', '5 años'],
  },
  'Primaria': {
    'III': ['1.º', '2.º'],
    'IV': ['3.º', '4.º'],
    'V': ['5.º', '6.º'],
  },
  'Secundaria': {
    'VI': ['1.º', '2.º'],
    'VII': ['3.º', '4.º', '5.º'],
  },
};

final gradosPorNivel = {
  for (final nivel in ciclosPorNivel.entries)
    nivel.key: nivel.value.values.expand((grados) => grados).toList(),
};

final gradosParaExamen = {
  ...gradosPorNivel,
  'Inicial': const ['4 años', '5 años'],
};
