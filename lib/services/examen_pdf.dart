import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/reactivos.dart';
import 'ia.dart';
import '../data/lecturas.dart';
import '../models/aula.dart';
import '../models/plan_examen.dart';

const tiposMaterial = ['Examen', 'Balotario', 'Simulacro'];
final verde = PdfColor.fromHex('#174D41'),
    claro = PdfColor.fromHex('#EFF5F1'),
    gris = PdfColor.fromHex('#A5B6AE'),
    arcillaPdf = PdfColor.fromHex('#913E2B');

pw.Text texto(
  String s, {
  double tam = 10,
  bool fuerte = false,
  PdfColor? color,
}) => pw.Text(
  s,
  style: pw.TextStyle(
    fontSize: tam,
    lineSpacing: 1.5,
    color: color ?? PdfColors.black,
    fontWeight: fuerte ? pw.FontWeight.bold : pw.FontWeight.normal,
  ),
);
pw.Widget gap(double alto) => pw.SizedBox(height: alto);

pw.Widget _dato(String nombre, String valor) => pw.Expanded(
  child: pw.Row(
    children: [
      texto('$nombre  ', fuerte: true, tam: 9),
      pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 2),
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: gris, width: .6)),
          ),
          child: texto(valor.isEmpty ? ' ' : valor),
        ),
      ),
      pw.SizedBox(width: 8),
    ],
  ),
);

pw.Widget _franja(String titulo, String mensaje) => pw.Container(
  width: double.infinity,
  padding: const pw.EdgeInsets.all(10),
  decoration: pw.BoxDecoration(
    color: claro,
    border: pw.Border(left: pw.BorderSide(color: verde, width: 2)),
  ),
  child: pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      texto(titulo, fuerte: true, color: verde),
      gap(3),
      texto(mensaje),
    ],
  ),
);

List<pw.Widget> _datos(
  PlanGrado p,
  String tipo,
  String docente,
  String institucion,
  String seccion,
  String competencia,
  Registro? formato,
) {
  final inicial = p.nivel == 'Inicial', oral = inicial || p.ciclo == 'III';
  return [
    texto(formato?['titulo'] ?? p.tema, tam: 19, fuerte: true, color: verde),
    gap(4),
    texto(
      '${p.curso}   /   ${p.nivel}   /   Ciclo ${p.ciclo}   /   ${p.valores.minutos} min',
      fuerte: true,
    ),
    gap(12),
    pw.Row(
      children: [
        pw.Expanded(
          child: pw.Column(
            children: [
              pw.Row(children: [_dato('Institución Educativa', institucion)]),
              gap(8),
              pw.Row(children: [_dato('Apellidos y nombres', '')]),
              gap(8),
              pw.Row(children: [_dato('Docente', docente)]),
              gap(8),
              pw.Row(
                children: [
                  _dato('Grado', p.grado),
                  _dato('Sección', seccion),
                  _dato('Fecha', ''),
                ],
              ),
            ],
          ),
        ),
        pw.Container(
          width: 98,
          padding: const pw.EdgeInsets.all(9),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: verde, width: .8),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(
            children: [
              texto(
                tipo == 'Balotario' ? 'Autoevaluación' : 'Calificación',
                tam: 9,
                color: verde,
                fuerte: true,
              ),
              gap(18),
              texto('____ / ${p.valores.preguntas}', tam: 12),
              gap(5),
              texto('Nivel  ____', tam: 9),
            ],
          ),
        ),
      ],
    ),
    gap(13),
    _franja(
      'Instrucciones generales',
      [
        if (formato != null) formato['instrucciones'] as String,
        if (oral)
          'La docente lee en voz alta cada consigna y registra la respuesta.',
        if (inicial)
          'Escucha y muestra tu respuesta. Puedes dibujar o señalar.'
        else
          'Usa lápiz o lapicero. Marca una sola alternativa o responde en el espacio indicado. Revisa tu trabajo.',
        if (tipo == 'Balotario')
          'Practica a tu ritmo y anota tus dudas para comentarlas en clase.',
        if (tipo == 'Simulacro') 'Trabaja sin ayuda y controla el tiempo.',
      ].join(' '),
    ),
    gap(9),
    texto('Capacidad evaluada · $competencia', fuerte: true, color: verde),
    if (tipo == 'Simulacro') ...[
      gap(7),
      texto(
        'Hora de inicio   ____ : ____            Hora de entrega   ____ : ____',
        fuerte: true,
      ),
    ],
    gap(6),
    texto(
      '01   /   ${formato?["seccion"] ?? (inicial ? "ACTIVIDADES GUIADAS" : "PREGUNTAS")}     ·     1 punto por actividad',
      tam: 9,
      color: arcillaPdf,
      fuerte: true,
    ),
  ];
}

pw.Widget _pregunta(Reactivo q, int numero, PlanGrado p) {
  final inicial = p.nivel == 'Inicial';
  final grande = inicial || p.ciclo == 'III';
  final tam = grande ? 14.0 : 11.0;
  return pw.Inseparable(
    child: pw.Padding(
      padding: const pw.EdgeInsets.only(top: 12),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                width: 24,
                height: 22,
                alignment: pw.Alignment.center,
                decoration: pw.BoxDecoration(
                  color: claro,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: texto('$numero', tam: 11, fuerte: true, color: verde),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(child: texto(q.texto, tam: tam, fuerte: true)),
              pw.SizedBox(width: 8),
              texto('1 pt', tam: 9, color: verde),
            ],
          ),
          gap(6),
          if (q.opciones.isEmpty)
            if (inicial)
              pw.Container(
                height: 130,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: gris),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
              )
            else
              for (var i = 0; i < (grande ? 4 : 3); i++)
                pw.Container(
                  height: grande ? 22 : 16,
                  decoration: pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(color: gris, width: .45),
                    ),
                  ),
                )
          else
            pw.Padding(
              padding: const pw.EdgeInsets.only(left: 32),
              child: pw.Row(
                children: [
                  for (final opcion in q.opciones.entries)
                    pw.Expanded(
                      child: pw.Row(
                        children: [
                          pw.Container(
                            width: 11,
                            height: 11,
                            decoration: pw.BoxDecoration(
                              shape: pw.BoxShape.circle,
                              border: pw.Border.all(color: verde, width: .8),
                            ),
                          ),
                          pw.SizedBox(width: 5),
                          texto('${opcion.key}.  ${opcion.value}', tam: tam),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          gap(5),
        ],
      ),
    ),
  );
}

Future<List<Documento>> producirMaterial(
  Aula aula,
  List<PlanGrado> planes, {
  required String tipo,
  required String docente,
  required String institucion,
  required String seccion,
  required String capacidad,
  required List<Registro> propias,
  MaterialIA? generado,
}) async {
  final base = pw.Font.ttf(
    await rootBundle.load('assets/fuentes/DMSans-Regular.ttf'),
  );
  final negrita = pw.Font.ttf(
    await rootBundle.load('assets/fuentes/Outfit-Bold.ttf'),
  );
  final ahora = DateTime.now();
  final lote = identificador();
  final salida = <Documento>[];
  final clave = <pw.Widget>[
    texto('Clave y solucionario docente', tam: 21, color: verde, fuerte: true),
    gap(6),
    texto('${planes.first.curso}   /   ${planes.first.tema}', fuerte: true),
    gap(8),
    _franja(
      'Criterios de revisión',
      'Cada acierto vale 1 punto. En las respuestas abiertas usa el criterio señalado y registra la evidencia. Revisa las consignas antes de aplicarlas.',
    ),
  ];
  Future<void> crear(
    String clase,
    String grupo,
    String codigo,
    List<pw.Widget> contenido,
    int cantidad,
  ) async {
    final doc = pw.Document(
      title: '$clase · ${planes.first.tema}',
      author: 'Amauta',
      theme: pw.ThemeData.withFont(base: base, bold: negrita),
    );
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(40, 32, 40, 32),
        maxPages: 150,
        header: (_) => pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 12),
          padding: const pw.EdgeInsets.only(bottom: 7),
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: verde, width: 1.4)),
          ),
          child: pw.Row(
            children: [
              texto(clase.toUpperCase(), tam: 12, fuerte: true, color: verde),
              pw.Spacer(),
              texto(aula.ugel, tam: 10, color: verde),
            ],
          ),
        ),
        footer: (c) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: gris, width: .5)),
          ),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: texto(
                  'Amauta  /  ${planes.first.curso}  /  $codigo',
                  tam: 8,
                  color: verde,
                ),
              ),
              texto('Página ${c.pageNumber} de ${c.pagesCount}', tam: 9),
            ],
          ),
        ),
        build: (_) => contenido,
      ),
    );
    final bytes = await doc.save();
    salida.add(
      Documento('${aula.raiz}pdf/$lote-${salida.length}', {
        'fecha': ahora.toIso8601String(),
        'titulo': planes.first.tema,
        'tipo': clase,
        'grupo': grupo,
        'curso': planes.first.curso,
        'codigo': codigo,
        'ugel': aula.ugel,
        'cantidad': cantidad,
        'contenido': base64Encode(bytes),
      }),
    );
  }

  var total = 0;
  for (final (i, p) in planes.indexed) {
    final formato = generado?.formato[p.grado];
    final remotas = generado?.preguntas[p.grado];
    final preguntas = remotas == null
        ? preguntasPara(p, propias)
        : <Reactivo>[
            for (final q in propias.where((e) => e['grado'] == p.grado))
              (
                texto: q['texto'] as String,
                opciones: <String, String>{},
                solucion: q['criterio'] as String,
              ),
            ...remotas,
          ];
    if (preguntas.length != p.valores.preguntas ||
        (generado != null &&
            remotas == null &&
            propias.where((e) => e['grado'] == p.grado).length !=
                preguntas.length)) {
      throw const FormatException();
    }
    final codigo = '${lote.substring(lote.length - 6).toUpperCase()}-${i + 1}';
    final habilidad = capacidad.isNotEmpty
        ? capacidad
        : formato != null
        ? formato['capacidad'] as String
        : esLectura(p)
        ? 'Obtener información del texto e interpretar las acciones de los personajes.'
        : preguntas.every((q) => q.opciones.isNotEmpty)
        ? 'Resolver problemas de cantidad mediante multiplicación.'
        : p.nivel == 'Inicial'
        ? 'Expresar lo aprendido con dibujos, objetos o gestos.'
        : 'Aplicar y comunicar lo aprendido sobre ${p.tema}.';
    await crear(tipo, p.grupo, codigo, [
      ..._datos(p, tipo, docente, institucion, seccion, habilidad, formato),
      if (esLectura(p)) ...[gap(8), _franja(lecturaDe(p).$1, lecturaDe(p).$2)],
      for (final (i, q) in preguntas.indexed) _pregunta(q, i + 1, p),
      if (tipo == 'Balotario') ...[
        pw.NewPage(freeSpace: 110),
        gap(14),
        _franja(
          '02   /   Mi repaso',
          'Señala qué preguntas necesitas practicar de nuevo.',
        ),
        gap(12),
        texto(
          'Ya puedo resolver estas preguntas    ___________________________________________',
        ),
        gap(12),
        texto(
          'Quiero pedir ayuda con    ____________________________________________________',
        ),
      ],
      if (tipo == 'Simulacro' &&
          preguntas.every((q) => q.opciones.isNotEmpty)) ...[
        pw.NewPage(),
        texto('Hoja de respuestas', tam: 19, color: verde, fuerte: true),
        gap(10),
        texto('${p.curso}   /   ${p.grupo}   /   $codigo'),
        gap(14),
        pw.Row(children: [_dato('Apellidos y nombres', '')]),
        gap(16),
        _franja(
          'Indicaciones',
          'Rellena solo un círculo por fila. Comprueba que el número coincida con la pregunta.',
        ),
        gap(14),
        for (int i = 0; i < preguntas.length; i++)
          pw.Container(
            height: 18,
            child: pw.Row(
              children: [
                pw.SizedBox(width: 35, child: texto('${i + 1}.', fuerte: true)),
                for (final letra in ['A', 'B', 'C', 'D']) ...[
                  pw.Container(
                    width: 10,
                    height: 10,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      border: pw.Border.all(color: verde, width: .7),
                    ),
                  ),
                  pw.SizedBox(width: 6),
                  pw.SizedBox(width: 85, child: texto(letra)),
                ],
              ],
            ),
          ),
      ],
    ], preguntas.length);
    total += preguntas.length;
    clave.addAll([
      pw.NewPage(freeSpace: 125),
      gap(14),
      texto('${p.grupo}   /   $codigo', tam: 14, fuerte: true, color: verde),
      gap(4),
      texto('Capacidad · $habilidad'),
      gap(6),
      pw.TableHelper.fromTextArray(
        data: [
          ['Preguntas', 'Valor por pregunta', 'Puntaje total'],
          ['1 a ${preguntas.length}', '1 punto', '${preguntas.length}'],
        ],
        headerDecoration: pw.BoxDecoration(color: claro),
        border: pw.TableBorder.all(color: gris, width: .4),
        cellStyle: const pw.TextStyle(fontSize: 10),
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
      ),
      for (final (i, q) in preguntas.indexed)
        pw.Inseparable(
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(top: 8),
            child: texto('${i + 1}.   ${q.solucion}'),
          ),
        ),
    ]);
  }
  if (generado != null && generado.preguntas.isNotEmpty) {
    if (generado.fuentes.isNotEmpty) {
      clave.addAll([
        gap(12),
        texto('Fuentes consultadas', fuerte: true),
        for (final fuente in generado.fuentes) texto(fuente),
      ]);
    }
    clave.addAll([
      gap(12),
      texto('Generado con IA. Revisar antes de aplicar.', tam: 9),
    ]);
  }
  await crear(
    'Clave',
    '${planes.map((p) => p.grado).join(", ")} de ${planes.first.nivel.toLowerCase()}',
    '${lote.substring(lote.length - 6).toUpperCase()}-D',
    clave,
    total,
  );
  return salida;
}
