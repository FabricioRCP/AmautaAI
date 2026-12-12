import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/plan_examen.dart';
import 'selector_opciones.dart';

class TarjetaGrado extends StatelessWidget {
  const TarjetaGrado(this.plan, {super.key, required this.alCambiar});
  final PlanGrado plan;
  final ValueChanged<ParametrosExamen?> alCambiar;

  Future<void> editar(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final cambios = await showDialog<ParametrosExamen>(
      context: context,
      builder: (context) => _EditorGrado(plan),
    );
    if (context.mounted && cambios != null) {
      alCambiar(cambios == plan.sugerencia ? null : cambios);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    final manual = plan.ajuste != null;
    final valores = plan.valores;
    Widget dato(IconData icono, String texto) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 17, color: c.secondary),
        const SizedBox(width: 5),
        Flexible(child: Text(texto, style: t.textTheme.labelMedium)),
      ],
    );
    return Card(
      semanticContainer: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.grupo,
                        style: t.textTheme.titleMedium!.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Ciclo ${plan.ciclo} · ${manual ? "Ajuste manual" : "Sugerido"}',
                        style: t.textTheme.bodySmall!.copyWith(
                          color: manual ? c.primary : c.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Editar ${plan.grupo}',
                  onPressed: () => editar(context),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                dato(Icons.signal_cellular_alt_rounded, valores.dificultad),
                dato(
                  Icons.fact_check_outlined,
                  '${valores.preguntas} ${valores.preguntas == 1 ? "pregunta" : "preguntas"}',
                ),
                dato(Icons.schedule_rounded, '${valores.minutos} min'),
              ],
            ),
            const Divider(height: 24),
            Text(
              manual
                  ? 'Recomendación local · ${plan.sugerencia.dificultad} · ${plan.sugerencia.preguntas} preg. · ${plan.sugerencia.minutos} min'
                  : plan.motivo,
              style: t.textTheme.bodySmall!.copyWith(
                color: c.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            if (manual)
              TextButton.icon(
                onPressed: () => alCambiar(null),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Usar recomendación'),
              ),
          ],
        ),
      ),
    );
  }
}

class _EditorGrado extends StatefulWidget {
  const _EditorGrado(this.plan);
  final PlanGrado plan;
  @override
  State<_EditorGrado> createState() => _EditorGradoState();
}

class _EditorGradoState extends State<_EditorGrado> {
  late String dificultad = widget.plan.valores.dificultad;
  late int? cantidad = widget.plan.valores.preguntas;
  late int? minutos = widget.plan.valores.minutos;
  final form = GlobalKey<FormState>();

  Widget numero(
    String nombre,
    int? valor,
    ValueChanged<int?> actualizar, {
    int? maximo,
  }) => TextFormField(
    key: ValueKey(nombre),
    initialValue: valor.toString(),
    onChanged: (texto) => actualizar(int.tryParse(texto)),
    keyboardType: TextInputType.number,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(4),
    ],
    decoration: InputDecoration(
      labelText: nombre,
      errorMaxLines: 2,
      helperText: maximo == null ? null : 'De 1 a $maximo',
    ),
    validator: (texto) {
      final n = int.tryParse(texto ?? '');
      if (n == null || n < 1) return 'Escribe al menos 1.';
      if (maximo != null && n > maximo) return 'Elige de 1 a $maximo.';
      return null;
    },
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
    scrollable: true,
    title: Text('Ajustar ${widget.plan.grupo}'),
    content: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectorOpciones(
            'Dificultad',
            dificultades,
            dificultad,
            (d) => setState(() => dificultad = d),
          ),
          const SizedBox(height: 14),
          numero('Preguntas', cantidad, (v) => cantidad = v, maximo: 30),
          const SizedBox(height: 14),
          numero('Duración en minutos', minutos, (v) => minutos = v),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, (
              dificultad: dificultad,
              preguntas: cantidad!,
              minutos: minutos!,
            ));
          }
        },
        child: const Text('Aplicar ajustes'),
      ),
    ],
  );
}
