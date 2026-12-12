import 'dart:convert';

import 'package:amauta_ai/services/gemini_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final invalido in [false, true]) {
    test(
      'Planificador conserva contexto y duración (primer intento inválido: $invalido)',
      () async {
        var llamadas = 0;
        final cliente = MockClient((r) async {
          llamadas++;
          final cuerpo = jsonDecode(r.body);
          expect(
            cuerpo['systemInstruction']['parts'][0]['text'],
            contains('Planificador'),
          );
          expect(
            cuerpo['generationConfig']['responseMimeType'],
            'application/json',
          );
          final datos = jsonDecode(cuerpo['contents'][0]['parts'][0]['text']);
          expect(datos['contexto'], 'Agua del valle');
          expect(datos['ugel'], 'UGEL Cusco');
          expect(datos['semanas'], 2);
          final plan = {
            'titulo': 'El agua',
            'unidades': [
              {
                'titulo': 'La lluvia',
                'competencia': 'Indaga',
                'semanas': [
                  for (final n in [1, 2])
                    {
                      'numero': invalido && llamadas == 1 ? 1 : n,
                      'contenido': 'Lluvia',
                      'actividad': 'Medir y comparar.',
                    },
                ],
              },
            ],
          };
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'candidates': [
                  {
                    'content': {
                      'parts': [
                        {'text': jsonEncode(plan)},
                      ],
                    },
                  },
                ],
              }),
            ),
            200,
          );
        });
        final servicio = GeminiService(cliente, clave: 'prueba');
        final plan = await servicio.planificar(
          ugel: 'UGEL Cusco',
          contexto: 'Agua del valle',
          nivel: 'Primaria',
          grado: '5.º de primaria',
          curso: 'Ciencia y Tecnología',
          semanas: 2,
        );
        expect(llamadas, invalido ? 2 : 1);
        expect(plan.paraCopiar('UGEL Cusco'), contains('Semana 2 · Lluvia'));
        servicio.cerrar();
      },
    );
  }
}
