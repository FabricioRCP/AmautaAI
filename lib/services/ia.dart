import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/lecturas.dart';
import '../data/reactivos.dart';
import '../models/aula.dart';
import '../models/plan_examen.dart';
import '../models/perfil_ugel.dart';
import '../models/borrador_perfil.dart';
import '../models/temario.dart';
import 'configuracion_ia.dart';
export 'configuracion_ia.dart';

const avisoIA =
    'Gemini recibe el tema y el perfil de la UGEL. Usa datos generales del grupo y omite información personal.';
final ia = ServicioIA(http.Client());

String _texto(dynamic valor, [int maximo = 1200]) {
  if (valor is! String || valor.trim().isEmpty || valor.length > maximo) {
    throw const FormatException();
  }
  return valor.trim();
}

class ServicioIA {
  ServicioIA(this.cliente);
  final http.Client cliente;
  bool disponible = false;
  Future<void> detectar() async {
    if (!kIsWeb) return;
    try {
      final respuesta = await cliente
          .get(Uri.base.resolve('/api/estado'))
          .timeout(const Duration(seconds: 3));
      final datos = jsonDecode(respuesta.body);
      disponible = datos['amauta'] == true && datos['configurada'] == true;
    } catch (_) {
      disponible = false;
    }
  }

  Future<T> pedir<T>(
    Agente agente,
    Registro datos,
    T Function(Registro) leer,
  ) async {
    for (var n = 0; n < 2; n++) {
      try {
        final respuesta = await cliente
            .post(
              Uri.base.resolve('/api/${agente.name}'),
              headers: {'Content-Type': 'application/json'},
              body: utf8.encode(
                jsonEncode({
                  ...datos,
                  if (n > 0) 'correccion': 'Comprueba estructura, longitudes, índices, claves y cantidad exacta por grado.',
                }),
              ),
            )
            .timeout(const Duration(seconds: 115));
        if (respuesta.statusCode == 422) throw const FormatException();
        if (respuesta.statusCode == 413) {
          throw const ErrorGemini(
            'Reduce el texto de las fuentes o la cantidad de preguntas.',
          );
        }
        if (respuesta.statusCode != 200 &&
            !respuesta.headers['content-type'].toString().contains(
              'application/json',
            )) {
          throw const ErrorGemini('Abre Amauta.command y vuelve a intentarlo.');
        }
        final cuerpo = jsonDecode(utf8.decode(respuesta.bodyBytes));
        if (respuesta.statusCode != 200) {
          throw ErrorGemini(cuerpo['error'] ?? 'Falló la solicitud.');
        }
        return leer(cuerpo['resultado'] as Registro);
      } on TimeoutException {
        throw const ErrorGemini(
          'La consulta demoró demasiado. Vuelve a intentarlo.',
        );
      } on http.ClientException {
        throw const ErrorGemini(
          'Se perdió la conexión con el servidor de Amauta.',
        );
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    throw ErrorGemini(
      '${agente.titulo} devolvió datos incompletos. Revisa el tema o reduce la cantidad de preguntas.',
    );
  }

  Future<BorradorPerfil> borrador(String ugel, PerfilUgel p) => pedir(
    Agente.perfil,
    {'ugel': ugel, 'perfil': p.aJson()},
    (r) => BorradorPerfil(
      _texto(r['zona']),
      _texto(r['estudiantes']),
      temasUnicos([
        ...p.refuerzos,
        for (final t in r['refuerzos'] as List) _texto(t, 100),
      ]),
    ),
  );

  Future<Temario> planificar(
    String ugel,
    PerfilUgel p,
    String nivel,
    String grado,
    String curso,
    String tema,
    int semanas,
  ) => pedir(Agente.temario, {
    'ugel': ugel,
    'perfil': p.aJson(),
    'nivel': nivel,
    'grado': grado,
    'curso': curso,
    'tema': tema,
    'semanas': semanas,
  }, (r) => Temario.leer(r, curso: curso, grado: grado, semanas: semanas));

  Future<Map<String, Registro>> porGrado(
    Agente agente,
    Registro datos,
    List<PlanGrado> planes,
    void Function(PlanGrado, Registro) validar,
  ) => pedir(agente, datos, (r) {
    final lista = r['grados'] as List;
    final grupos = {for (final g in lista) g['grado'] as String: g as Registro};
    if (lista.length != planes.length) throw const FormatException();
    for (final p in planes) {
      final g = grupos[p.grado];
      if (g == null) throw const FormatException();
      validar(p, g);
    }
    return grupos;
  });
}

class MaterialIA {
  final preguntas = <String, List<Reactivo>>{};
  final formato = <String, Registro>{};
  final fuentes = <String>[];
}

class EvaluacionIA {
  EvaluacionIA(this.servicio, this.ugel, this.perfil, this.tipo, this.planes);
  final ServicioIA servicio;
  final String ugel, tipo;
  final PerfilUgel perfil;
  final List<PlanGrado> planes;
  Registro get base => {
    'ugel': ugel,
    'perfil': perfil.aJson()..remove('fuentes'),
    'material': tipo,
    'nivel': planes.first.nivel,
    'curso': planes.first.curso,
    'tema': planes.first.tema,
  };
  Registro plan(PlanGrado p) => {
    'grado': p.grado,
    'ciclo': p.ciclo,
    'dificultad': p.valores.dificultad,
    'cantidad': p.valores.preguntas,
    'minutos': p.valores.minutos,
    'manual': p.ajuste != null,
  };

  Future<Map<String, Registro>> recomendar() => servicio.porGrado(
    Agente.contexto,
    {...base, 'planes': planes.map(plan).toList()},
    planes,
    (p, g) {
      final cantidad = g['cantidad'], min = g['minutos'];
      if (cantidad is! int ||
          cantidad < 1 ||
          cantidad > 30 ||
          min is! int ||
          min < 1 ||
          min > 9999 ||
          !dificultades.contains(g['dificultad'])) {
        throw const FormatException();
      }
      _texto(g['motivo'], 500);
      _texto(g['distribucion'], 500);
    },
  );

  List<Reactivo> leerPreguntas(
    Registro g,
    int cantidad,
    List<Reactivo>? revisadas,
  ) {
    final salida = <Reactivo>[];
    final vistas = <String>{};
    final lista = g['preguntas'] as List;
    if (lista.length != cantidad) throw const FormatException();
    for (final (i, q) in lista.indexed) {
      final texto = _texto(q['enunciado'], 350);
      if (!vistas.add(texto.toLowerCase())) throw const FormatException();
      final opciones = [
        for (final s in q['alternativas'] as List) _texto(s, 100),
      ];
      final letra = (q['correcta'] as String).trim().toUpperCase();
      if (opciones.isNotEmpty) {
        if (planes.first.nivel == 'Inicial' ||
            opciones.length != 4 ||
            opciones.map((s) => s.toLowerCase()).toSet().length != 4 ||
            !RegExp('^[ABCD]\$').hasMatch(letra)) {
          throw const FormatException();
        }
      } else if (letra.isNotEmpty) {
        throw const FormatException();
      }
      if (revisadas != null &&
          (revisadas[i].opciones.length != opciones.length ||
              letra.isNotEmpty &&
                  !revisadas[i].solucion.startsWith('$letra · '))) {
        throw const FormatException();
      }
      final motivo = _texto(q['justificacion'], 500);
      salida.add((
        texto: texto,
        opciones: {for (final (j, s) in opciones.indexed) 'ABCD'[j]: s},
        solucion: letra.isEmpty ? motivo : '$letra · $motivo',
      ));
    }
    return salida;
  }

  Future<MaterialIA> generar({
    required List<Registro> propias,
    required String capacidad,
    required bool rapido,
    required Map<String, Registro>? analisis,
    required void Function(Agente) progreso,
  }) async {
    final material = MaterialIA();
    final n = {
      for (final p in planes)
        p.grado:
            p.valores.preguntas -
            propias.where((q) => q['grado'] == p.grado).length,
    };
    final activos = planes.where((p) => n[p.grado]! > 0).toList();
    if (activos.isEmpty) return material;
    progreso(Agente.contexto);
    final propuestas = analisis ?? await recomendar();
    final datos = <String, dynamic>{
      ...base,
      'capacidadSolicitada': capacidad,
      'planes': [
        for (final p in activos)
          {
            ...plan(p),
            'cantidadIA': n[p.grado],
            'distribucion': propuestas[p.grado]!['distribucion'],
            if (esLectura(p)) 'lectura': lecturaDe(p).$2,
          },
      ],
    };
    Future<void> avanzar(Agente agente) async {
      await Future<void>.delayed(const Duration(milliseconds: 650));
      progreso(agente);
    }

    if (!rapido) {
      await avanzar(Agente.fuentes);
      final referencias = perfil.fuentes
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final aprobadas = await servicio.pedir(
        Agente.fuentes,
        {
          'curso': planes.first.curso,
          'tema': planes.first.tema,
          'fuentes': [
            for (final (i, s) in referencias.indexed)
              {'indice': i + 1, 'texto': s},
          ],
        },
        (r) {
          final aceptadas = <String>{};
          final vistos = <int>{};
          for (final f in r['fuentes'] as List) {
            final i = f['indice'] as int;
            if (i < 1 || i > referencias.length || !vistos.add(i)) {
              throw const FormatException();
            }
            const buenas = ['alta', 'media'];
            if (buenas.contains(f['confianza']) &&
                buenas.contains(f['relevancia'])) {
              aceptadas.add(referencias[i - 1]);
            }
          }
          if (vistos.length != referencias.length) {
            throw const FormatException();
          }
          return aceptadas;
        },
      );
      material.fuentes.addAll(aprobadas);
      datos['fuentes'] = material.fuentes;
      await avanzar(Agente.contenido);
      datos['sintesis'] = await servicio.porGrado(
        Agente.contenido,
        datos,
        activos,
        (p, g) {
          for (final campo in [
            'competencia',
            'capacidad',
            'desempeno',
            'contenidos',
            'contexto',
          ]) {
            _texto(g[campo]);
          }
        },
      );
    }
    for (final agente in [
      Agente.preguntas,
      Agente.revision,
      if (!rapido) Agente.adaptacion,
    ]) {
      await avanzar(agente);
      final grupos = await servicio.porGrado(agente, datos, activos, (p, g) {
        leerPreguntas(
          g,
          n[p.grado]!,
          agente == Agente.adaptacion ? material.preguntas[p.grado] : null,
        );
      });
      for (final p in activos) {
        material.preguntas[p.grado] = leerPreguntas(
          grupos[p.grado]!,
          n[p.grado]!,
          null,
        );
      }
      datos['versionAnterior'] = grupos.values.toList();
    }
    await avanzar(Agente.formato);
    material.formato.addAll(
      await servicio.porGrado(Agente.formato, datos, activos, (p, g) {
        for (final campo in [
          'titulo',
          'instrucciones',
          'capacidad',
          'seccion',
        ]) {
          _texto(g[campo], campo == 'instrucciones' ? 320 : 145);
        }
      }),
    );
    return material;
  }
}
