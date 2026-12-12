import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../models/examen.dart';
import '../services/examen_pdf.dart';
import '../widgets/barra_resultado.dart';
import '../widgets/pagina.dart';

class ResultadoExamen extends StatefulWidget {
  const ResultadoExamen(
    this.examen,
    this.ugel, {
    super.key,
    required this.otro,
    this.ejemplo = false,
    this.practica = false,
  });
  final bool practica;
  final Examen examen;
  final String ugel;
  final bool ejemplo;
  final VoidCallback otro;
  @override
  State<ResultadoExamen> createState() => _ResultadoExamenState();
}

class _ResultadoExamenState extends State<ResultadoExamen> {
  final seleccion = <int, String>{};
  bool verClave = false, exportando = false;
  void avisar(String texto) {
    if (mounted) mostrarAvisoResultado(context, texto);
  }

  Future<void> copiar() async {
    try {
      await Clipboard.setData(
        ClipboardData(
          text: widget.examen.paraCopiar(widget.ugel, conClave: verClave),
        ),
      );
      avisar(
        verClave ? 'Examen y clave copiados.' : 'Examen copiado sin la clave.',
      );
    } catch (_) {
      avisar('No se pudo copiar. Comprueba el permiso del portapapeles.');
    }
  }

  Future<void> exportar() async {
    if (exportando) return;
    setState(() => exportando = true);
    try {
      final bytes = await crearPdf(widget.examen, widget.ugel);
      if (!mounted) return;
      final nombre = widget.practica
          ? 'Amauta - práctica de ${widget.examen.grado}.pdf'
          : 'Amauta - examen.pdf';
      await Printing.sharePdf(bytes: bytes, filename: nombre);
    } catch (_) {
      avisar('No se pudo exportar el PDF. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => exportando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.examen, t = Theme.of(context), c = t.colorScheme;
    return Column(
      children: [
        Expanded(
          child: ContenidoPagina([
            if (widget.ejemplo) const Text('Datos de demostración'),
            Portada(e.titulo, '${widget.ugel} · ${e.curso} · ${e.grado}'),
            for (final p in e.preguntas)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: CircleAvatar(
                          backgroundColor: c.secondaryContainer,
                          foregroundColor: c.onSecondaryContainer,
                          child: Text('${p.numero}'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(p.enunciado, style: t.textTheme.titleMedium),
                      for (final a in p.alternativas.entries)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: OutlinedButton(
                            onPressed: () =>
                                setState(() => seleccion[p.numero] = a.key),
                            style: OutlinedButton.styleFrom(
                              alignment: Alignment.centerLeft,
                              backgroundColor: seleccion[p.numero] == a.key
                                  ? c.secondaryContainer
                                  : null,
                              foregroundColor: c.onSurface,
                            ),
                            child: Text('${a.key}.  ${a.value}'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            Card(
              child: ExpansionTile(
                shape: const Border(),
                title: const Text('Clave de respuestas'),
                initiallyExpanded: verClave,
                onExpansionChanged: (valor) => setState(() => verClave = valor),
                children: [
                  for (final p in e.preguntas)
                    ListTile(
                      title: Text('${p.numero}.  ${p.correcta}'),
                      subtitle: Text(p.justificacion),
                    ),
                ],
              ),
            ),
          ]),
        ),
        BarraResultado(
          volverAPlanes: widget.practica,
          copiar: copiar,
          exportando: exportando,
          exportar: exportar,
          otro: widget.otro,
        ),
      ],
    );
  }
}
