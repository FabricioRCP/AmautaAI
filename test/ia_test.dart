import 'dart:convert';

import 'package:amauta_ai/models/perfil_ugel.dart';
import 'package:amauta_ai/services/ia.dart';
import 'package:amauta_ai/services/recomendacion_local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final perfil = PerfilUgel()
    ..zona = 'Valle'
    ..fuentes = 'Texto de la UGEL';
  final planes = recomendarPorGrado(
    nivel: 'Primaria',
    grados: ['3.º', '4.º'],
    curso: 'Matemática',
    tema: 'La feria',
    perfil: perfil,
    ajustes: {
      for (final g in ['3.º', '4.º'])
        g: (preguntas: 2, minutos: 15, dificultad: 'Básica'),
    },
  );
  test('Modo rápido agrupa los grados, conserva las preguntas propias y reintenta una respuesta incompleta', () async {
    final llamadas = <String>[];
    final cliente = MockClient((r) async {
      final agente = r.url.pathSegments.last;
      llamadas.add(agente);
      final datos = jsonDecode(utf8.decode(r.bodyBytes));
      expect(datos['perfil'], {'zona': 'Valle'});
      expect(r.headers.containsKey('x-goog-api-key'), isFalse);
      final grupos = [
        for (final p in datos['planes'])
          {
            'grado': p['grado'],
            if (agente == 'formato') ...{
              'capacidad': 'Calcular',
              'seccion': 'A',
              'titulo': 'La feria',
              'instrucciones': 'Resuelve.',
            } else
              'preguntas': [
                for (int i = 0; i < p['cantidadIA']; i++)
                  {
                    'enunciado': 'Ejercicio $i',
                    'alternativas': ['1', '2', '3', '4'],
                    'correcta': 'A',
                    'justificacion': 'Es uno.',
                  },
              ],
          },
      ];
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'resultado': {'grados': llamadas.length == 1 ? [] : grupos},
          }),
        ),
        200,
      );
    });
    final material =
        await EvaluacionIA(
          ServicioIA(cliente),
          'UGEL',
          perfil,
          'Examen',
          planes,
        ).generar(
          propias: [
            {'grado': '3.º'},
          ],
          capacidad: '',
          rapido: true,
          analisis: {
            for (final p in planes) p.grado: {'distribucion': 'Números'},
          },
          progreso: (_) {},
        );
    expect(llamadas, ['preguntas', 'preguntas', 'revision', 'formato']);
    expect(material.preguntas['3.º']!.length, 1);
    expect(material.preguntas['4.º']!.length, 2);
    expect(material.formato['4.º']!['titulo'], 'La feria');
  });
  test(
    'El rechazo de Google llega al docente sin reemplazarlo por una plantilla',
    () async {
      final cliente = MockClient(
        (r) async => http.Response(
          '{"error":"Clave rechazada"}',
          502,
          headers: {'content-type': 'application/json'},
        ),
      );
      await expectLater(
        ServicioIA(cliente).borrador('UGEL', perfil),
        throwsA(
          isA<ErrorGemini>().having(
            (e) => e.mensaje,
            'mensaje',
            'Clave rechazada',
          ),
        ),
      );
    },
  );
}
