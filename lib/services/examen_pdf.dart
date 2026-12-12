import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/examen.dart';

Future<Uint8List> crearPdf(Examen examen, String ugel) async {
  final fuente = pw.Font.ttf(
    await rootBundle.load('assets/fuentes/DMSans-Regular.ttf'),
  );
  final negrita = pw.Font.ttf(
    await rootBundle.load('assets/fuentes/Outfit-Bold.ttf'),
  );
  final pdf = pw.Document(
    title: examen.titulo,
    author: 'Amauta',
    theme: pw.ThemeData.withFont(base: fuente, bold: negrita),
  );
  final verde = PdfColor.fromHex('#204e41');
  final titulo = pw.TextStyle(
    fontSize: 20,
    fontWeight: pw.FontWeight.bold,
    color: verde,
  );
  final cuerpo = pw.TextStyle(fontSize: 11, lineSpacing: 2);
  pw.Widget cabecera(pw.Context _) => pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 14),
    padding: const pw.EdgeInsets.only(bottom: 6),
    decoration: pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: verde)),
    ),
    child: pw.Text(
      'Amauta   /   $ugel',
      style: pw.TextStyle(color: verde, fontWeight: pw.FontWeight.bold),
    ),
  );
  pw.Widget pie(pw.Context c) => pw.Align(
    alignment: pw.Alignment.centerRight,
    child: pw.Text(
      'Página ${c.pageNumber} de ${c.pagesCount}',
      style: const pw.TextStyle(fontSize: 9),
    ),
  );
  pw.MultiPage pagina(List<pw.Widget> contenido) => pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(40),
    header: cabecera,
    footer: pie,
    build: (_) => contenido,
  );
  pdf.addPage(
    pagina([
      pw.Text(examen.titulo, style: titulo),
      pw.Text('${examen.curso}   ·   ${examen.grado}'),
      pw.SizedBox(height: 14),
      pw.Text(
        'Nombre: ___________________________________      Fecha: ______________',
      ),
      for (final p in examen.preguntas) ...[
        pw.SizedBox(height: 12),
        pw.Inseparable(
          canSpan:
              p.enunciado.length + p.alternativas.values.join().length > 1200,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                '${p.numero}.  ${p.enunciado}',
                style: cuerpo.copyWith(fontWeight: pw.FontWeight.bold),
              ),
              for (final a in p.alternativas.entries)
                pw.Padding(
                  padding: const pw.EdgeInsets.fromLTRB(13, 3, 0, 0),
                  child: pw.Text('${a.key}.  ${a.value}', style: cuerpo),
                ),
            ],
          ),
        ),
      ],
    ]),
  );
  pdf.addPage(
    pagina([
      pw.Text('Clave de respuestas', style: titulo),
      pw.Text(examen.titulo),
      for (final p in examen.preguntas) ...[
        pw.SizedBox(height: 10),
        pw.Text(
          '${p.numero}.  ${p.correcta}   ·   ${p.justificacion}',
          style: cuerpo,
        ),
      ],
    ]),
  );
  return pdf.save();
}
