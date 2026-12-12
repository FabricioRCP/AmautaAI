import 'package:material_ui/material_ui.dart';

class SelectorOpciones extends StatelessWidget {
  const SelectorOpciones(
    this.titulo,
    this.valores,
    this.seleccionado,
    this.cambiar, {
    super.key,
  });
  final String titulo, seleccionado;
  final List<String> valores;
  final ValueChanged<String> cambiar;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(titulo, style: Theme.of(context).textTheme.titleMedium),
      Wrap(
        spacing: 6,
        children: [
          for (final v in valores)
            ChoiceChip(
              label: Text(v),
              selected: seleccionado == v,
              onSelected: (_) => cambiar(v),
            ),
        ],
      ),
    ],
  );
}
