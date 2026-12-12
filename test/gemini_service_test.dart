import 'dart:convert';

import 'package:amauta_ai/services/gemini_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const parametros = {'ugel': 'UGEL Puno', 'contexto': 'Cultivo de quinua'};
  final datos = {
    'titulo': 'La cosecha',
    'curso': 'Matemática',
    'grado': '4.º',
    'preguntas': [
      for (int i = 1; i <= 5; i++)
        {
          'numero': i,
          'enunciado': '¿Cuánto es $i × 5?',
          'alternativas': {'A': '${i * 5}', 'B': '1', 'C': '2', 'D': '3'},
          'correcta': 'A',
          'justificacion': 'Sumamos $i grupos de 5.',
        },
    ],
  };
  http.Response respuesta(String texto) => http.Response.bytes(
    utf8.encode(
      jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': texto},
              ],
            },
          },
        ],
      }),
    ),
    200,
  );
  test('Encadena tres agentes, conserva las fuentes y reintenta solo el JSON inválido', () async {
    int llamadas = 0;
    final roles = <String>[], pasos = <int>[];
    final servicio = GeminiService(
      MockClient((req) async {
        llamadas++;
        final cuerpo = jsonDecode(req.body);
        expect(
          cuerpo['generationConfig']['responseMimeType'],
          'application/json',
        );
        final solicitud = jsonDecode(cuerpo['contents'][0]['parts'][0]['text']);
        expect(solicitud['contexto'], parametros['contexto']);
        if (llamadas > 1) {
          expect(
            solicitud['examenAnterior']['titulo'],
            llamadas == 4 ? 'Revisado' : 'Generado',
          );
        }
        roles.add(cuerpo['systemInstruction']['parts'][0]['text']);
        if (llamadas == 2) return respuesta('{}');
        return respuesta(
          jsonEncode({
            ...datos,
            'titulo': ['Generado', '', 'Revisado', 'Final'][llamadas - 1],
          }),
        );
      }),
      clave: 'prueba',
    );
    final examen = await servicio.generar(
      solicitud: parametros,
      cantidad: 5,
      progreso: pasos.add,
    );
    expect(examen.titulo, 'Final');
    expect(llamadas, 4);
    expect(pasos, [0, 1, 2]);
    expect(roles[0], contains('Generador'));
    expect(roles[1], contains('Revisor'));
    expect(roles[3], contains('Adaptador'));
    servicio.cerrar();
  });
  for (final (codigo, maximo, mensaje) in [
    (429, 1, 'Límite'),
    (403, 1, 'clave'),
    (200, 2, 'incompletas'),
  ]) {
    test('Maneja el estado $codigo sin superar $maximo intentos', () async {
      int llamadas = 0;
      final servicio = GeminiService(
        MockClient((_) async {
          llamadas++;
          return http.Response('{}', codigo);
        }),
        clave: 'prueba',
      );
      await expectLater(
        servicio.generar(solicitud: parametros, cantidad: 5, progreso: (_) {}),
        throwsA(
          isA<ErrorGemini>().having(
            (e) => e.mensaje,
            'mensaje',
            contains(mensaje),
          ),
        ),
      );
      expect(llamadas, maximo);
      servicio.cerrar();
    });
  }
}
