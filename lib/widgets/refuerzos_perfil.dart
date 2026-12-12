import 'package:material_ui/material_ui.dart';

import '../data/areas_curriculares.dart';
import '../models/perfil_ugel.dart';
import 'panel_perfil.dart';

const _sugerencias = [
  'Comprensión lectora',
  'Resolución de problemas',
  'Expresión oral',
  'Fracciones',
  'Escritura',
  'Cuidado del agua',
];

class RefuerzosPerfil extends StatelessWidget {
  const RefuerzosPerfil(this.perfil, this.actualizar, {super.key});
  final PerfilUgel perfil;
  final void Function(VoidCallback) actualizar;

  Future<void> editarTema(BuildContext context, [String? anterior]) async {
    final texto = await showDialog<String>(
      context: context,
      builder: (context) => _EditarTema(perfil.refuerzos, anterior),
    );
    if (texto == null || !context.mounted) return;
    actualizar(() {
      if (anterior == null) {
        perfil.refuerzos.add(texto);
      } else {
        perfil.refuerzos[perfil.refuerzos.indexOf(anterior)] = texto;
      }
    });
  }

  Future<void> elegirArea(BuildContext context) async {
    final areas = areasPorNivel.values.expand((a) => a).toSet().toList()
      ..sort();
    final area = await mostrarPanelPerfil<String>(context, 'Elige un área', [
      for (final nombre in areas)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(nombre),
          trailing: perfil.logros.containsKey(nombre)
              ? const Icon(Icons.check_rounded)
              : null,
          onTap: () => Navigator.pop(context, nombre),
        ),
    ]);
    if (area == null || !context.mounted) return;
    final logro = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(area),
        children: [
          for (final valor in ['Inicio', 'Proceso', 'Logro esperado'])
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              onPressed: () => Navigator.pop(context, valor),
              child: Text(valor),
            ),
        ],
      ),
    );
    if (logro == null || !context.mounted) return;
    actualizar(() {
      perfil.pendienteEvaluar = false;
      perfil.logros[area] = logro;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Temas por reforzar', style: t.titleMedium),
        const SizedBox(height: 6),
        const Text(
          'Elige sugerencias o añade un tema. Toca una etiqueta para editarla.',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final tema in perfil.refuerzos)
              InputChip(
                label: Text(tema, overflow: TextOverflow.ellipsis),
                tooltip: tema,
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .secondaryContainer,
                onPressed: () => editarTema(context, tema),
                onDeleted: () =>
                    actualizar(() => perfil.refuerzos.remove(tema)),
              ),
            ActionChip(
              avatar: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Añadir tema'),
              onPressed: () => editarTema(context),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text('Sugerencias', style: t.labelLarge),
        Wrap(
          spacing: 6,
          children: [
            for (final idea in _sugerencias)
              if (!perfil.refuerzos.any(
                (s) => s.toLowerCase() == idea.toLowerCase(),
              ))
                ActionChip(
                  label: Text(idea, overflow: TextOverflow.ellipsis),
                  onPressed: () => actualizar(() => perfil.refuerzos.add(idea)),
                ),
          ],
        ),
        const Divider(height: 32),
        Text('Nivel de logro por área', style: t.titleMedium),
        if (perfil.logros.isEmpty)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Pendiente de evaluar'),
            value: perfil.pendienteEvaluar,
            onChanged: (v) =>
                actualizar(() => perfil.pendienteEvaluar = v == true),
          ),
        for (final registro in perfil.logros.entries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(registro.key),
            subtitle: Text(registro.value),
            trailing: IconButton(
              tooltip: 'Quitar ${registro.key}',
              icon: const Icon(Icons.close_rounded),
              onPressed: () =>
                  actualizar(() => perfil.logros.remove(registro.key)),
            ),
          ),
        OutlinedButton.icon(
          onPressed: () => elegirArea(context),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Registrar o cambiar logro'),
        ),
      ],
    );
  }
}

class _EditarTema extends StatefulWidget {
  const _EditarTema(this.temas, this.anterior);
  final List<String> temas;
  final String? anterior;
  @override
  State<_EditarTema> createState() => _EditarTemaState();
}

class _EditarTemaState extends State<_EditarTema> {
  late String texto = widget.anterior ?? '';
  @override
  Widget build(BuildContext context) {
    final repetido = widget.temas.any(
      (t) => t != widget.anterior && t.toLowerCase() == texto.toLowerCase(),
    );
    return AlertDialog(
      scrollable: true,
      title: Text(widget.anterior == null ? 'Añadir tema' : 'Editar tema'),
      content: TextFormField(
        autofocus: true,
        initialValue: widget.anterior,
        onChanged: (v) => setState(() => texto = v.trim()),
        decoration: InputDecoration(
          labelText: 'Tema',
          errorText: repetido ? 'Ya está en la lista.' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: repetido || texto.isEmpty
              ? null
              : () => Navigator.pop(context, texto),
          child: const Text('Aceptar'),
        ),
      ],
    );
  }
}
