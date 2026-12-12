import 'package:material_ui/material_ui.dart';

import '../data/areas_curriculares.dart';
import '../data/grados.dart';
import '../data/practica_feria.dart';
import '../data/temas_examen.dart';
import '../models/perfil_ugel.dart';
import '../models/plan_examen.dart';
import '../services/recomendacion_local.dart';
import '../widgets/accion_principal.dart';
import '../widgets/ajustes_grado.dart';
import '../widgets/pagina.dart';
import '../widgets/panel_perfil.dart';
import '../widgets/resumen_perfil.dart';
import '../widgets/selector_opciones.dart';
import '../widgets/transiciones.dart';
import 'revision_examenes.dart';

class FormularioExamen extends StatefulWidget {
  const FormularioExamen({
    super.key,
    required this.ugel,
    this.perfil,
    required this.ejemplo,
  });
  final String ugel;
  final PerfilUgel? perfil;
  final Widget Function(VoidCallback cerrar) ejemplo;

  @override
  State<FormularioExamen> createState() => _FormularioExamenState();
}

class _FormularioExamenState extends State<FormularioExamen> {
  final tema = TextEditingController();
  final ajustes = <String, ParametrosExamen>{};
  final temasPropios = <(String, String), String>{};
  final vacio = PerfilUgel();
  String nivel = 'Primaria', curso = 'Matemática';
  final elegidos = <String>{};
  bool? segundaLengua;
  bool mostrarEjemplo = false;
  bool seleccionManual = false;

  PerfilUgel get perfil => widget.perfil ?? vacio;
  List<String> get grados =>
      gradosParaExamen[nivel]!.where(elegidos.contains).toList();
  List<String> get ideas => ideasDeTema(nivel, grados, curso);
  bool get usaCastellano =>
      segundaLengua ??
      (perfil.lengua.isNotEmpty
          ? perfil.lengua != 'Castellano'
          : perfil.bilingue == true);

  List<String> get cursos => areasParaGrados(
    nivel,
    grados,
    castellanoComoSegundaLengua: usaCastellano,
  );

  @override
  void initState() {
    super.initState();
    iniciarDesdePerfil();
  }

  @override
  void didUpdateWidget(FormularioExamen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.perfil != oldWidget.perfil) {
      if (!seleccionManual && ajustes.isEmpty && temasPropios.isEmpty) {
        iniciarDesdePerfil();
      } else {
        revisarCurso();
      }
    }
  }

  @override
  void dispose() {
    tema.dispose();
    super.dispose();
  }

  void iniciarDesdePerfil() {
    final niveles = gradosParaExamen.keys.where(
      (n) => gradosDelPerfil(n).isNotEmpty,
    );
    nivel = niveles.isEmpty || niveles.contains('Primaria')
        ? 'Primaria'
        : niveles.first;
    seleccionarIniciales();
  }

  List<String> gradosDelPerfil(String n) => gradosParaExamen[n]!
      .where((g) => perfil.grados[n]?.contains(g) == true)
      .toList();

  void seleccionarIniciales() {
    elegidos
      ..clear()
      ..addAll(gradosDelPerfil(nivel));
    if (elegidos.isEmpty) {
      elegidos.add(
        nivel == 'Primaria' ? '4.º' : gradosParaExamen[nivel]!.first,
      );
    }
    ajustes.clear();
    revisarCurso();
  }

  void revisarCurso() {
    if (!cursos.contains(curso)) {
      curso = cursos.contains('Comunicación') ? 'Comunicación' : cursos.first;
      ajustes.clear();
    }
    final valor = temasPropios[(nivel, curso)] ?? ideas.first;
    if (tema.text != valor) tema.text = valor;
  }

  void cambiarNivel(String nuevo) {
    if (nuevo == nivel) return;
    FocusScope.of(context).unfocus();
    setState(() {
      seleccionManual = true;
      nivel = nuevo;
      seleccionarIniciales();
    });
  }

  void cambiarGrado(String grado, bool elegir) {
    FocusScope.of(context).unfocus();
    setState(() {
      seleccionManual = true;
      if (elegir) {
        elegidos.add(grado);
      } else {
        elegidos.remove(grado);
      }
      revisarCurso();
    });
  }

  Future<void> elegirCurso() async {
    FocusScope.of(context).unfocus();
    var segunda = usaCastellano;
    final puedeOfrecer =
        nivel != 'Inicial' || (grados.length == 1 && grados.first == '5 años');
    final nuevo = await mostrarPanelPerfil<String>(
      context,
      'Cursos de ${nivel.toLowerCase()}',
      [
        StatefulBuilder(
          builder: (context, actualizar) {
            final disponibles = areasParaGrados(
              nivel,
              grados,
              castellanoComoSegundaLengua: segunda,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (puedeOfrecer)
                  CheckboxListTile(
                    key: const ValueKey('castellano'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'Mi grupo aprende castellano como segunda lengua',
                    ),
                    value: segunda,
                    onChanged: (v) => actualizar(() => segunda = v == true),
                  )
                else
                  const Text(
                    'Castellano como segunda lengua está disponible solo al elegir 5 años.',
                  ),
                const Divider(),
                for (final area in disponibles)
                  ListTile(
                    key: ValueKey('curso-$area'),
                    selected: area == curso,
                    contentPadding: EdgeInsets.zero,
                    title: Text(area),
                    trailing: area == curso
                        ? const Icon(Icons.check_rounded)
                        : null,
                    onTap: () => Navigator.pop(context, area),
                  ),
              ],
            );
          },
        ),
      ],
    );
    if (!mounted || nuevo == null) return;
    setState(() {
      seleccionManual = true;
      if (segunda != usaCastellano) segundaLengua = segunda;
      if (curso != nuevo) ajustes.clear();
      curso = nuevo;
      revisarCurso();
    });
  }

  Widget selectorCurso() => Semantics(
    button: true,
    child: InkWell(
      key: const ValueKey('curso'),
      borderRadius: BorderRadius.circular(20),
      onTap: elegirCurso,
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Curso',
          prefixIcon: Icon(Icons.menu_book_rounded),
          suffixIcon: Icon(Icons.expand_more_rounded),
        ),
        child: Text(curso, style: Theme.of(context).textTheme.bodyLarge),
      ),
    ),
  );

  Widget selectorGrados() {
    final inicial = nivel == 'Inicial';
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(inicial ? 'Edades' : 'Grados', style: t.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          elegidos.isEmpty
              ? (inicial
                    ? 'Elige al menos una edad.'
                    : 'Elige al menos un grado.')
              : elegidos.length > 1
              ? 'Multigrado · ${elegidos.length} planes independientes'
              : (inicial
                    ? 'Puedes marcar ambas edades.'
                    : 'Puedes marcar varios grados.'),
          style: t.textTheme.bodySmall!.copyWith(
            color: elegidos.isEmpty
                ? t.colorScheme.error
                : t.colorScheme.secondary,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final grado in gradosParaExamen[nivel]!)
              FilterChip(
                key: ValueKey('grado-$grado'),
                label: Text(grado),
                selected: elegidos.contains(grado),
                onSelected: (valor) => cambiarGrado(grado, valor),
              ),
          ],
        ),
      ],
    );
  }

  Widget campoTema() {
    final t = Theme.of(context);
    final activos = <String>{tema.text.trim().toLowerCase()};
    final grupos = {
      'Sugerencias': ideas,
      'Por reforzar en tu UGEL': perfil.refuerzos,
    };
    final opciones = {
      for (final grupo in grupos.entries)
        grupo.key: grupo.value
            .where((s) => activos.add(s.trim().toLowerCase()))
            .toList(),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('tema'),
          controller: tema,
          minLines: 1,
          maxLines: 4,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (v) => setState(() => temasPropios[(nivel, curso)] = v),
          decoration: InputDecoration(
            labelText: 'Tema',
            hintText: 'Escribe o elige un tema',
            prefixIcon: const Icon(Icons.lightbulb_outline_rounded),
            errorText: tema.text.trim().isEmpty
                ? 'Escribe o elige un tema.'
                : null,
            suffixIcon: tema.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Borrar tema',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() {
                      tema.clear();
                      temasPropios[(nivel, curso)] = '';
                    }),
                  ),
          ),
        ),
        for (final grupo in opciones.entries)
          if (grupo.value.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              grupo.key,
              style: t.textTheme.labelMedium!.copyWith(
                color: t.colorScheme.onSurfaceVariant,
              ),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final nombre in grupo.value)
                  ActionChip(
                    label: Text(nombre, overflow: TextOverflow.ellipsis),
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      setState(() {
                        tema.text = nombre;
                        temasPropios[(nivel, curso)] = nombre;
                      });
                    },
                  ),
              ],
            ),
          ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (mostrarEjemplo) {
      return widget.ejemplo(() => setState(() => mostrarEjemplo = false));
    }
    final t = Theme.of(context);
    final planes = recomendarPorGrado(
      nivel: nivel,
      grados: grados,
      curso: curso,
      tema: tema.text,
      perfil: perfil,
      ajustes: ajustes,
    );
    final tienePractica = planes.isNotEmpty && planes.every(admitePractica);
    final varios = planes.length > 1;
    final etiqueta = tienePractica
        ? (varios ? 'Preparar ${planes.length} prácticas' : 'Preparar práctica')
        : (varios ? 'Revisar ${planes.length} planes' : 'Revisar plan');
    return ContenidoPagina([
      Portada('Nuevo examen', widget.ugel, breve: true),
      Row(
        children: [
          Expanded(child: Text('Tu clase', style: t.textTheme.titleLarge)),
          Flexible(
            flex: 2,
            child: TextButton.icon(
              icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
              label: const Text('Ver examen de ejemplo'),
              onPressed: () {
                FocusScope.of(context).unfocus();
                setState(() => mostrarEjemplo = true);
              },
            ),
          ),
        ],
      ),
      SelectorOpciones(
        'Nivel',
        gradosParaExamen.keys.toList(),
        nivel,
        cambiarNivel,
      ),
      selectorGrados(),
      selectorCurso(),
      campoTema(),
      const Divider(height: 1),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune_rounded, color: t.colorScheme.secondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Recomendación local',
                  style: t.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            planes.isEmpty
                ? 'Completa la selección y el tema para ver la propuesta.'
                : perfil.aJson().isEmpty
                ? 'Usamos valores de referencia. Completa el Espacio de la UGEL para adaptarlos a tu grupo.'
                : 'Ajusta cada propuesta con el lápiz o conserva los valores sugeridos.',
            style: t.textTheme.bodyMedium!.copyWith(
              color: t.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      for (final plan in planes)
        TarjetaGrado(
          plan,
          key: ValueKey('plan-${plan.grupo}'),
          alCambiar: (v) => setState(() {
            if (v == null) {
              ajustes.remove(plan.grado);
            } else {
              ajustes[plan.grado] = v;
            }
          }),
        ),
      if (planes.isNotEmpty)
        Text(
          tienePractica
              ? 'Incluye ejercicios de multiplicación preparados en este dispositivo para cada grado.'
              : 'El plan reúne el tema, la dificultad, la cantidad de preguntas y el tiempo. No incluye preguntas redactadas.',
          style: t.textTheme.bodySmall!.copyWith(
            color: t.colorScheme.onSurfaceVariant,
          ),
        ),
      AccionPrincipal(
        etiqueta,
        Icons.arrow_forward_rounded,
        key: const ValueKey('revisarPlanes'),
        degradado: true,
        alPulsar: planes.isEmpty
            ? null
            : () {
                FocusScope.of(context).unfocus();
                Navigator.push(
                  context,
                  rutaSuave(
                    context,
                    (_) => RevisionExamenes(widget.ugel, planes),
                  ),
                );
              },
      ),
      if (perfil.aJson().isNotEmpty) AccesoPerfil(perfil),
    ]);
  }
}
