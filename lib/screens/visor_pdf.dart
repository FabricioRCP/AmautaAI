import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../models/aula.dart';
import '../widgets/controles.dart';

class VisorPdf extends StatefulWidget {
  const VisorPdf(this.doc, {super.key, this.aviso});
  final Documento doc;
  final String? aviso;
  @override
  State<VisorPdf> createState() => _VisorPdfState();
}

class _VisorPdfState extends State<VisorPdf> {
  late final bytes = widget.doc.bytes;
  final zoom = TransformationController();
  final paginas = <Uint8List>[];
  int indice = 0;
  bool terminado = false;
  String? error;
  @override
  void initState() {
    super.initState();
    cargar();
    if (widget.aviso != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) avisar(context, widget.aviso!);
      });
    }
  }

  @override
  void dispose() {
    zoom.dispose();
    super.dispose();
  }

  Future<void> cargar() async {
    try {
      await for (final hoja in Printing.raster(
        bytes,
        dpi: 125,
      ).timeout(const Duration(seconds: 22))) {
        if (!mounted) return;
        final png = await hoja.toPng();
        if (!mounted) return;
        setState(() => paginas.add(png));
      }
      if (paginas.isEmpty) throw StateError('PDF vacío');
      if (mounted) setState(() => terminado = true);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'No se pudo cargar la vista. Puedes descargar el PDF o volver a intentarlo con conexión.',
        );
      }
    }
  }

  Future<void> exportar(bool imprimir) async {
    try {
      if (imprimir) {
        await Printing.layoutPdf(
          onLayout: (_) => bytes,
          name: widget.doc.nombre,
          dynamicLayout: false,
        );
      } else {
        await Printing.sharePdf(bytes: bytes, filename: widget.doc.nombre);
      }
    } catch (_) {
      if (mounted) {
        avisar(context, 'No se pudo abrir la opción de impresión o descarga.');
      }
    }
  }

  void mover(int cambio) {
    zoom.value = Matrix4.identity();
    setState(() => indice += cambio);
  }

  void ampliar() {
    zoom.value = zoom.value.getMaxScaleOnAxis() > 1.01
        ? Matrix4.identity()
        : Matrix4.diagonal3Values(1.8, 1.8, 1);
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    return Scaffold(
      appBar: AppBar(
        title: Text(doc.tipo, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Ampliar o ajustar',
            onPressed: ampliar,
            icon: const Icon(Icons.zoom_in_rounded),
          ),
          IconButton(
            tooltip: 'Imprimir',
            onPressed: () => exportar(true),
            icon: const Icon(Icons.print_outlined),
          ),
          IconButton(
            tooltip: 'Descargar o compartir',
            onPressed: () => exportar(false),
            icon: const Icon(Icons.download_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Text(
                '${doc.titulo} · ${doc.grupo}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
            if (!terminado && error == null) const LinearProgressIndicator(),
            if (error != null)
              Padding(padding: const EdgeInsets.all(14), child: Text(error!)),
            Expanded(
              child: ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: paginas.isEmpty
                    ? Center(
                        child: error == null
                            ? const Text('Abriendo PDF…')
                            : FilledButton(
                                onPressed: () => exportar(false),
                                child: const Text('Descargar PDF'),
                              ),
                      )
                    : InteractiveViewer(
                        transformationController: zoom,
                        minScale: 1,
                        maxScale: 5,
                        child: GestureDetector(
                          onDoubleTap: ampliar,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Image.memory(
                                paginas[indice],
                                fit: BoxFit.contain,
                                gaplessPlayback: true,
                                semanticLabel:
                                    'Página ${indice + 1} de ${doc.titulo}',
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  tooltip: 'Página anterior',
                  onPressed: indice > 0 ? () => mover(-1) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Flexible(
                  child: Text(
                    'Página ${paginas.isEmpty ? 0 : indice + 1} de ${terminado ? paginas.length : "…"}',
                  ),
                ),
                IconButton(
                  tooltip: 'Página siguiente',
                  onPressed: indice + 1 < paginas.length
                      ? () => mover(1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
