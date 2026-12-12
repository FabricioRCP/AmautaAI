import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../models/aula.dart';
import '../models/perfil_ugel.dart';
import '../services/examen_pdf.dart';
import '../widgets/controles.dart';
import '../widgets/pagina.dart';
import '../widgets/transiciones.dart';
import 'formulario_examen.dart';
import 'visor_pdf.dart';

void nuevoMaterial(
  BuildContext context,
  Aula aula,
  PerfilUgel perfil, [
  String tipo = 'Examen',
]) {
  Navigator.push(
    context,
    rutaSuave(
      context,
      (_) => Scaffold(
        appBar: AppBar(title: const Text('Crear material')),
        body: FormularioExamen(aula: aula, perfil: perfil, tipo: tipo),
      ),
    ),
  );
}

class Examenes extends StatefulWidget {
  const Examenes(this.aula, this.perfil, {super.key});
  final Aula aula;
  final PerfilUgel perfil;
  @override
  State<Examenes> createState() => _ExamenesState();
}

class _ExamenesState extends State<Examenes> {
  String consulta = '', filtro = 'Todo';
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final archivos = widget.aula.documentos;
    final visibles = archivos
        .where(
          (d) =>
              (filtro == 'Todo' || filtro == d.tipo) &&
              '${d.titulo} ${d.grupo} ${d.curso} ${d.tipo}'
                  .toLowerCase()
                  .contains(consulta),
        )
        .toList();
    return ContenidoPagina([
      Portada('Mis exámenes', widget.aula.ugel, breve: true),
      Agregar(
        'Nuevo examen',
        () => nuevoMaterial(context, widget.aula, widget.perfil),
      ),
      Wrap(
        spacing: 10,
        runSpacing: 6,
        children: [
          for (final tipo in tiposMaterial.skip(1))
            FilledButton.tonalIcon(
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(tipo),
              onPressed: () =>
                  nuevoMaterial(context, widget.aula, widget.perfil, tipo),
            ),
        ],
      ),
      if (!widget.aula.almacen.persistente)
        const Text(
          'Almacenamiento temporal. Descarga una copia antes de salir.',
        ),
      if (archivos.isEmpty)
        const Bloque([
          Icon(Icons.folder_open_rounded, size: 36),
          Text('Tu biblioteca está vacía', textAlign: TextAlign.center),
          Text(
            'Aquí se guardarán los PDF de cada grado y sus claves docentes.',
            textAlign: TextAlign.center,
          ),
        ])
      else ...[
        TextField(
          decoration: const InputDecoration(
            labelText: 'Buscar por título, curso o grado',
            prefixIcon: Icon(Icons.search_rounded),
          ),
          onChanged: (v) => setState(() => consulta = v.trim().toLowerCase()),
        ),
        Wrap(
          spacing: 5,
          children: [
            for (final tipo in ['Todo', ...tiposMaterial, 'Clave'])
              ChoiceChip(
                label: Text(tipo),
                selected: filtro == tipo,
                onSelected: (_) => setState(() => filtro = tipo),
              ),
          ],
        ),
        Text('${visibles.length} PDF', style: t.textTheme.titleMedium),
        if (visibles.isEmpty)
          const Text('No hay resultados para esta búsqueda.'),
        for (final doc in visibles)
          _Archivo(doc, widget.aula, key: ValueKey(doc.id)),
      ],
    ]);
  }
}

class _Archivo extends StatelessWidget {
  const _Archivo(this.doc, this.aula, {super.key});
  final Documento doc;
  final Aula aula;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final fecha = DateTime.parse(doc.datos['fecha']).toLocal();
    void abrir() =>
        Navigator.push(context, rutaSuave(context, (_) => VisorPdf(doc)));
    return EntradaSuave(
      child: Bloque([
        Row(
          children: [
            Icon(
              doc.tipo == 'Clave'
                  ? Icons.key_rounded
                  : Icons.picture_as_pdf_outlined,
              color: t.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(doc.tipo, style: t.textTheme.titleMedium)),
            Text(
              '${fecha.day}/${fecha.month}/${fecha.year}',
              style: t.textTheme.bodySmall,
            ),
          ],
        ),
        InkWell(
          onTap: abrir,
          child: Text(doc.titulo, style: t.textTheme.titleLarge),
        ),
        Text(
          '${doc.curso} · ${doc.grupo}\n${doc.datos["ugel"]} · ${doc.datos["cantidad"]} preg.',
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.tonalIcon(
              icon: const Icon(Icons.visibility_outlined, size: 18),
              label: const Text('Ver PDF'),
              onPressed: abrir,
            ),
            IconButton(
              tooltip: 'Descargar o compartir',
              onPressed: () async {
                try {
                  await Printing.sharePdf(
                    bytes: doc.bytes,
                    filename: doc.nombre,
                  );
                } catch (_) {
                  if (context.mounted) avisar(context, 'No se pudo descargar.');
                }
              },
              icon: const Icon(Icons.download_rounded),
            ),
            IconButton(
              tooltip: 'Eliminar PDF',
              onPressed: () async {
                if (await confirmarBorrado(
                  context,
                  '${doc.tipo} · ${doc.titulo} · ${doc.grupo}',
                )) {
                  try {
                    await aula.quitarPdf(doc);
                  } catch (_) {
                    if (context.mounted) {
                      avisar(context, 'No se pudo eliminar el PDF.');
                    }
                  }
                }
              },
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
      ]),
    );
  }
}
