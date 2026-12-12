const modeloGemini = 'gemini-3.1-flash-lite';
const modeloGemma = 'gemma-4-26b-a4b-it';

enum Agente {
  contexto('Analista de contexto', 'Propone dificultad, tiempo y cantidad'),
  fuentes(
    'Validador de fuentes',
    'Revisa las referencias aportadas',
    modeloGemma,
  ),
  contenido(
    'Procesador de información',
    'Organiza competencias por grado',
    modeloGemma,
  ),
  preguntas('Generador de preguntas', 'Redacta actividades y claves'),
  revision('Validador pedagógico', 'Comprueba contenidos y respuestas'),
  adaptacion(
    'Adaptador lingüístico',
    'Ajusta el lenguaje al grupo',
    modeloGemma,
  ),
  formato('Maquetador', 'Prepara el título y las instrucciones'),
  temario('Planificador', 'Diseña actividades semanales'),
  perfil('Asesor de UGEL', 'Prepara un borrador del perfil');

  const Agente(this.titulo, this.tarea, [this.modelo = modeloGemini]);
  final String titulo, tarea, modelo;
  bool get usaGemma => modelo == modeloGemma;
  String get familia => usaGemma ? 'Gemma' : 'Gemini';
}

class ErrorGemini implements Exception {
  const ErrorGemini(this.mensaje);
  final String mensaje;
}
