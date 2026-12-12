import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/practica_feria.dart';
import '../models/plan_examen.dart';
import '../widgets/pagina.dart';
import '../widgets/transiciones.dart';
import 'resultado_examen.dart';

class RevisionExamenes extends StatelessWidget {
  const RevisionExamenes(this.ugel, this.planes, {super.key});
  final String ugel;
  final List<PlanGrado> planes;

  Future<void> copiar(BuildContext context) async {
    String aviso;
    try {
      await Clipboard.setData(ClipboardData(text: textoDePlanes(ugel, planes)));
      aviso = planes.length == 1 ? 'Plan copiado.' : 'Planes copiados.';
    } catch (_) {
      aviso = 'No se pudo copiar. Revisa el permiso del portapapeles.';
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(aviso)));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final practicas = {
      for (final plan in planes)
        if (admitePractica(plan)) plan.grado: practicaFeria(plan),
    };
    return Pagina('Revisión por grado', [
      Portada(planes.first.tema, '${planes.first.curso} · $ugel', breve: true),
      Text(
        practicas.isEmpty
            ? 'Plan de evaluación'
            : 'Prácticas de multiplicación',
        style: t.textTheme.titleLarge,
      ),
      Text(
        practicas.isEmpty
            ? 'Este plan organiza la evaluación por grado. Las preguntas quedan a cargo del docente.'
            : 'Prácticas locales con su clave. Revisa las preguntas antes de usarlas. El PDF de cada práctica incluye las respuestas al final.',
      ),
      for (final plan in planes)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${plan.grupo} · Ciclo ${plan.ciclo}',
                  style: t.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(plan.resumen),
                const SizedBox(height: 8),
                Text(
                  plan.ajuste == null ? plan.motivo : 'Ajuste del docente',
                  style: t.textTheme.bodySmall!.copyWith(
                    color: t.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (practicas[plan.grado] case final examen?) ...[
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.description_outlined, size: 18),
                    label: Text('Abrir práctica de ${plan.grado}'),
                    onPressed: () => Navigator.push(
                      context,
                      rutaSuave(
                        context,
                        (context) => Scaffold(
                          appBar: AppBar(
                            title: Text('Práctica de ${plan.grado}'),
                          ),
                          body: ResultadoExamen(
                            examen,
                            ugel,
                            practica: true,
                            otro: () => Navigator.pop(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      FilledButton.icon(
        onPressed: () => copiar(context),
        icon: const Icon(Icons.copy_rounded, size: 18),
        label: Text(planes.length == 1 ? 'Copiar plan' : 'Copiar planes'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Volver a editar'),
      ),
    ]);
  }
}
