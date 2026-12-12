import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/temario.dart';

Future<Uint8List> crearPdfTemario(Temario plan, String ugel) async {
  final base = pw.Font.ttf(
    await rootBundle.load('assets/fuentes/DMSans-Regular.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fuentes/Outfit-Bold.ttf'),
  );
  final doc = pw.Document(
    title: plan.titulo,
    author: 'Amauta',
    theme: pw.ThemeData.withFont(base: base, bold: bold),
  );
  final verde = PdfColor.fromHex('#204e41');
  final cabecera = pw.TextStyle(
    fontSize: 15,
    fontWeight: pw.FontWeight.bold,
    color: verde,
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(42),
      header: (_) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 14),
        child: pw.Text('Amauta   /   $ugel', style: pw.TextStyle(color: verde)),
      ),
      footer: (c) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Página ${c.pageNumber} de ${c.pagesCount}',
          style: const pw.TextStyle(fontSize: 9),
        ),
      ),
      build: (_) => [
        pw.Text(
          plan.titulo,
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 22,
            color: verde,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text('${plan.curso} · ${plan.grado} · ${plan.duracion}'),
        for (final (i, u) in plan.unidades.indexed) ...[
          pw.NewPage(freeSpace: 110),
          pw.SizedBox(height: 16),
          pw.Text('Unidad ${i + 1} · ${u.titulo}', style: cabecera),
          pw.SizedBox(height: 5),
          pw.Text('Competencia: ${u.competencia}'),
          for (final s in u.semanas)
            pw.Inseparable(
              // Conserva la actividad en la misma página que su semana.
              canSpan: s.contenido.length + s.actividad.length > 1200,
              child: pw.Padding(
                padding: const pw.EdgeInsets.fromLTRB(10, 10, 0, 0),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Semana ${s.numero} · ${s.contenido}',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text('Actividad: ${s.actividad}'),
                  ],
                ),
              ),
            ),
        ],
      ],
    ),
  );
  return doc.save();
}
