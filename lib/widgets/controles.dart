import 'package:material_ui/material_ui.dart';

import 'transiciones.dart';

void avisar(BuildContext context, String mensaje) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mensaje)));
}

Future<bool> confirmarBorrado(BuildContext context, String elemento) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('¿Eliminar este registro?'),
        content: Text(elemento),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    ) ??
    false;

class Agregar extends StatefulWidget {
  const Agregar(this.texto, this.accion, {super.key});
  final String texto;
  final VoidCallback accion;
  @override
  State<Agregar> createState() => _AgregarState();
}

class _AgregarState extends State<Agregar> {
  bool activo = false;
  bool pulsado = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => activo = true),
    onExit: (_) => setState(() => activo = false),
    child: Listener(
      onPointerDown: (_) => setState(() => pulsado = true),
      onPointerUp: (_) => setState(() => pulsado = false),
      onPointerCancel: (_) => setState(() => pulsado = false),
      child: AnimatedScale(
        duration: tiempo(context, pulsado ? 85 : 180),
        scale: pulsado ? .966 : (activo ? 1.02 : 1),
        child: FilledButton.icon(
          onPressed: widget.accion,
          icon: AnimatedRotation(
            turns: activo || pulsado ? .25 : 0,
            duration: tiempo(context),
            child: const Icon(Icons.add_rounded),
          ),
          label: Text(widget.texto),
        ),
      ),
    ),
  );
}

Widget listaOpciones(
  String etiqueta,
  List<String> lista,
  String actual,
  ValueChanged<String> cambiar,
) => DropdownButtonFormField<String>(
  key: ValueKey('$etiqueta-$actual'),
  initialValue: actual,
  isExpanded: true,
  itemHeight: null,
  decoration: InputDecoration(labelText: etiqueta),
  items: [
    for (final item in lista) DropdownMenuItem(value: item, child: Text(item)),
  ],
  onChanged: (v) {
    if (v != null) cambiar(v);
  },
);

class Bloque extends StatelessWidget {
  const Bloque(this.hijos, {super.key});
  final List<Widget> hijos;
  @override
  Widget build(BuildContext context) => Card(
    semanticContainer: false,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: hijos,
      ),
    ),
  );
}
