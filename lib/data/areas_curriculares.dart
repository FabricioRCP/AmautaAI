// MINEDU, CNEB (tabla 4) y programas de Educación Básica Regular, capítulo VI.
// https://www.minedu.gob.pe/curriculo/pdf/curriculo-nacional-de-la-educacion-basica.pdf
const castellanoSegundaLengua = 'Castellano como segunda lengua';
const inglesLenguaExtranjera = 'Inglés como lengua extranjera';

const areasPorNivel = {
  'Inicial': [
    'Personal Social',
    'Psicomotriz',
    'Comunicación',
    'Matemática',
    'Ciencia y Tecnología',
    castellanoSegundaLengua,
  ],
  'Primaria': [
    'Matemática',
    'Comunicación',
    'Personal Social',
    'Ciencia y Tecnología',
    'Arte y Cultura',
    'Educación Física',
    'Educación Religiosa',
    inglesLenguaExtranjera,
    castellanoSegundaLengua,
  ],
  'Secundaria': [
    'Matemática',
    'Comunicación',
    'Ciencias Sociales',
    'Desarrollo Personal, Ciudadanía y Cívica',
    'Ciencia y Tecnología',
    'Arte y Cultura',
    'Educación Física',
    'Educación Religiosa',
    inglesLenguaExtranjera,
    'Educación para el Trabajo',
    castellanoSegundaLengua,
  ],
};

// En Inicial el castellano como segunda lengua solo evalúa comprensión oral.
List<String> areasParaGrados(
  String nivel,
  Iterable<String> grados, {
  required bool castellanoComoSegundaLengua,
}) {
  final aplicaCastellano =
      castellanoComoSegundaLengua &&
      (nivel != 'Inicial' ||
          (grados.isNotEmpty && grados.every((g) => g == '5 años')));
  return areasPorNivel[nivel]!.where((area) {
    if (area == castellanoSegundaLengua) return aplicaCastellano;
    if (area == inglesLenguaExtranjera && nivel == 'Primaria') {
      return !castellanoComoSegundaLengua;
    }
    return true;
  }).toList();
}
