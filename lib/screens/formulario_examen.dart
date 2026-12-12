import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../services/ia.dart';

import '../data/areas_curriculares.dart';
import '../data/grados.dart';
import '../models/aula.dart';
import '../services/examen_pdf.dart';
import '../services/asesor_local.dart';
import '../widgets/controles.dart';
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
import 'visor_pdf.dart';

class FormularioExamen extends StatefulWidget {
  const FormularioExamen({
    super.key,
    required this.aula,
    this.perfil,
    required this.tipo,
  });
  final Aula aula;
  final String tipo;
  final PerfilUgel? perfil;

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
  late String tipo = widget.tipo;
  String docente = '', colegio = '', seccion = '', capacidad = '';
  final preguntasPorArea = <(String, String), List<Registro>>{};
  List<Registro> get propias =>
      preguntasPorArea.putIfAbsent((nivel, curso), () => []);
  bool creando = false;
  bool usarGemini = ia.disponible;
  bool rapido = false;
  Agente? paso;
  Timer? espera;
  String? consulta, errorIA;
  Map<String, Registro>? sugerencias;
  int version = 0;

  void programarConsulta(List<PlanGrado> planes) {
    final id = usarGemini && planes.isNotEmpty
        ? jsonEncode([
            nivel,
            grados,
            curso,
            tema.text.trim(),
            tipo,
            perfil.aJson(),
          ])
        : null;
    if (id == consulta) return;
    consulta = id;
    final actual = ++version;
    espera?.cancel();
    sugerencias = null;
    errorIA = null;
    if (id == null) return;
    espera = Timer(const Duration(milliseconds: 1000), () async {
      try {
        final respuestas = await EvaluacionIA(
          ia,
          widget.aula.ugel,
          perfil,
          tipo,
          planes,
        ).recomendar();
        if (mounted && version == actual) {
          setState(() => sugerencias = respuestas);
        }
      } on ErrorGemini catch (e) {
        if (mounted && version == actual) setState(() => errorIA = e.mensaje);
      }
    });
  }

  PlanGrado aplicarSugerencia(PlanGrado plan) {
    final g = sugerencias?[plan.grado];
    if (g == null) return plan;
    return PlanGrado(
      nivel: plan.nivel,
      grado: plan.grado,
      ciclo: plan.ciclo,
      curso: plan.curso,
      tema: plan.tema,
      sugerencia: (
        dificultad: g['dificultad'] as String,
        preguntas: g['cantidad'] as int,
        minutos: g['minutos'] as int,
      ),
      motivo: g['motivo'],
      ajuste: plan.ajuste,
    );
  }

  Widget progreso() {
    final pasos = Agente.values.take(7).where((a) => !rapido || !a.usaGemma);
    return ContenidoPagina([
      if (!usarGemini || paso == null) ...[
        const LinearProgressIndicator(),
        const Text('Preparando los PDF y la clave…'),
      ] else ...[
        Text(
          'Preparando material',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        for (final a in pasos)
          Card(
            child: ListTile(
              title: Text(a.titulo),
              subtitle: Text('${a.familia} · ${a.tarea}'),
              leading: paso == a
                  ? const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    )
                  : Icon(
                      a.index < paso!.index
                          ? Icons.check_circle
                          : Icons.schedule_outlined,
                    ),
            ),
          ),
      ],
    ]);
  }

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
    espera?.cancel();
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
      if (curso != nuevo) {
        ajustes.clear();
      }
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
          maxLength: 120,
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

  Future<void> editarPregunta([Registro? q]) async {
    String grado = q?['grado'] ?? grados.first;
    String texto = q?['texto'] ?? '', criterio = q?['criterio'] ?? '';
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Pregunta propia'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              listaOpciones('Grado', grados, grado, (v) => grado = v),
              for (final esTexto in [true, false])
                TextFormField(
                  initialValue: esTexto ? texto : criterio,
                  maxLines: 4,
                  minLines: 2,
                  maxLength: 300,
                  decoration: InputDecoration(
                    labelText: esTexto ? 'Pregunta' : 'Criterio o solución',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Completa este dato.'
                      : null,
                  onChanged: (v) {
                    if (esTexto) {
                      texto = v.trim();
                    } else {
                      criterio = v.trim();
                    }
                  },
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    setState(() {
      final registro = {'grado': grado, 'texto': texto, 'criterio': criterio};
      if (q == null) {
        propias.add(registro);
      } else {
        propias[propias.indexOf(q)] = registro;
      }
    });
  }

  Future<void> generar(List<PlanGrado> planes) async {
    if (creando || planes.isEmpty) return;
    for (final plan in planes) {
      if (propias.where((e) => e['grado'] == plan.grado).length >
          plan.valores.preguntas) {
        avisar(
          context,
          'Aumenta la cantidad de preguntas de ${plan.grado} para incluir todas las tuyas.',
        );
        return;
      }
    }
    FocusScope.of(context).unfocus();
    setState(() {
      creando = true;
      paso = null;
      errorIA = null;
    });
    try {
      final aula = widget.aula;
      MaterialIA? generado;
      if (usarGemini) {
        generado = await EvaluacionIA(ia, aula.ugel, perfil, tipo, planes)
            .generar(
              propias: propias,
              capacidad: capacidad,
              rapido: rapido,
              analisis: sugerencias,
              progreso: (a) {
                if (!mounted) {
                  throw const ErrorGemini('Se cerró la generación.');
                }
                setState(() => paso = a);
              },
            );
        if (!mounted) return;
        setState(() => paso = null);
      }
      final archivos = await producirMaterial(
        aula,
        planes,
        tipo: tipo,
        docente: docente,
        institucion: colegio,
        seccion: seccion,
        capacidad: capacidad,
        propias: propias,
        generado: generado,
      );
      if (!mounted) return;
      final ejemplos = [
        for (final plan in planes)
          if (plan.ajuste != null)
            ejemploDocente(plan, perfil, planes.length > 1),
        ...aula.lista('aprendizaje'),
      ].take(60).toList();
      await aula.guardarPdf(archivos, ejemplos: ejemplos);
      if (!mounted) return;
      final mensaje = aula.almacen.persistente
          ? '$tipo guardado en Mis exámenes'
          : 'Guardado solo en esta sesión. Descarga una copia.';
      Navigator.pushReplacement(
        context,
        rutaSuave(context, (_) => VisorPdf(archivos.first, aviso: mensaje)),
      );
    } on ErrorGemini catch (e) {
      if (mounted) {
        setState(() {
          creando = false;
          errorIA = '${paso?.titulo ?? "Gemini"} · ${e.mensaje}';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => creando = false);
        avisar(
          context,
          'No se pudo crear o guardar el PDF. Revisa el espacio disponible e inténtalo de nuevo.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    if (creando) return progreso();
    final iniciales = recomendarConModelo(
      recomendarPorGrado(
        nivel: nivel,
        grados: grados,
        curso: curso,
        tema: tema.text,
        perfil: perfil,
        ajustes: ajustes,
      ),
      perfil,
      widget.aula.lista('aprendizaje'),
    );
    programarConsulta(iniciales);
    final planes = iniciales.map(aplicarSugerencia).toList();
    final esperando =
        usarGemini &&
        consulta != null &&
        sugerencias == null &&
        errorIA == null;
    final cargado =
        perfil.aJson().isNotEmpty ||
        widget.aula.lista('aprendizaje').isNotEmpty;
    return ContenidoPagina([
      Portada(
        tipo == 'Examen' ? 'Nuevo examen' : tipo,
        widget.aula.ugel,
        breve: true,
      ),
      if (ia.disponible) ...[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Usar Gemini'),
          subtitle: usarGemini ? const Text(avisoIA) : null,
          value: usarGemini,
          onChanged: (v) => setState(() => usarGemini = v),
        ),
        if (usarGemini)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Modo rápido'),
            subtitle: Text(
              rapido ? '4 agentes de Gemini' : '7 agentes de Gemini y Gemma',
            ),
            value: rapido,
            onChanged: (v) => setState(() => rapido = v),
          ),
      ],
      SelectorOpciones(
        'Material',
        tiposMaterial,
        tipo,
        (v) => setState(() => tipo = v),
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
      if (!ia.disponible)
        const Text('Modo local · Abre Amauta.command para usar Gemini.'),
      Card(
        child: ExpansionTile(
          title: const Text('Datos del encabezado'),
          subtitle: const Text('Opcionales · puedes completarlos a mano'),
          leading: const Icon(Icons.add_circle_outline_rounded),
          childrenPadding: const EdgeInsets.all(14),
          children: [
            for (final (nombre, valor, cambiar)
                in <(String, String, ValueChanged<String>)>[
                  ('Institución Educativa', colegio, (v) => colegio = v),
                  ('Docente', docente, (v) => docente = v),
                  ('Sección', seccion, (v) => seccion = v),
                  ('Capacidad evaluada', capacidad, (v) => capacidad = v),
                ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  initialValue: valor,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: nombre,
                    counterText: '',
                  ),
                  onChanged: cambiar,
                ),
              ),
          ],
        ),
      ),
      if (esperando) const LinearProgressIndicator(),
      if (errorIA != null)
        Bloque([
          Text(errorIA!, style: TextStyle(color: t.colorScheme.error)),
          if (sugerencias == null)
            TextButton(
              onPressed: () => setState(() => consulta = null),
              child: const Text('Reintentar recomendación'),
            ),
          OutlinedButton(
            onPressed: () => setState(() => usarGemini = false),
            child: const Text('Usar modo local'),
          ),
        ]),
      Row(
        children: [
          Icon(Icons.tune_rounded, color: t.colorScheme.secondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              sugerencias != null
                  ? 'Recomendado por Gemini'
                  : esperando
                  ? 'Consultando a Gemini…'
                  : cargado
                  ? 'Recomendado por IA local'
                  : 'Valores de referencia',
              style: t.textTheme.titleLarge,
            ),
          ),
        ],
      ),
      Text(
        planes.isEmpty
            ? 'Elige grados y escribe un tema.'
            : usarGemini && (esperando || sugerencias != null)
            ? 'Revisa los valores de cada grado. Puedes cambiarlos con el lápiz.'
            : cargado
            ? 'El modelo compara casos de ejemplo y tus ajustes anteriores en esta UGEL. Usa el lápiz para cambiar la propuesta.'
            : 'Completa el Espacio de la UGEL para personalizar las sugerencias. Puedes ajustar cada grado.',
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
      if (planes.isNotEmpty) ...[
        Text('Personaliza las preguntas', style: t.textTheme.titleMedium),
        const Text(
          'Tus preguntas reemplazan las primeras del grado elegido. Amauta completa las demás con ejercicios o consignas abiertas. Revisa el PDF antes de aplicarlo.',
        ),
        for (final q in propias)
          if (elegidos.contains(q['grado']))
            Card(
              child: ListTile(
                title: Text(q['texto']),
                subtitle: Text(q['grado']),
                onTap: () => editarPregunta(q),
                trailing: IconButton(
                  tooltip: 'Quitar pregunta',
                  onPressed: () => setState(() => propias.remove(q)),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ),
        OutlinedButton.icon(
          onPressed: editarPregunta,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Añadir pregunta'),
        ),
      ],
      AccionPrincipal(
        'Generar PDF y clave',
        Icons.picture_as_pdf_rounded,
        key: const ValueKey('revisarPlanes'),
        degradado: true,
        alPulsar: planes.isEmpty || (usarGemini && sugerencias == null)
            ? null
            : () => generar(planes),
      ),
      if (perfil.aJson().isNotEmpty) AccesoPerfil(perfil),
    ]);
  }
}
