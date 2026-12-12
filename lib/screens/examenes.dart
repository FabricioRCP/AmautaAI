import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/examen.dart';
import '../data/grados.dart';
import '../models/perfil_ugel.dart';
import '../widgets/resumen_perfil.dart';
import '../services/gemini_service.dart';
import '../widgets/accion_principal.dart';
import '../widgets/aviso.dart';
import '../widgets/transiciones.dart';
import '../widgets/indicador_agente.dart';
import '../widgets/pagina.dart';
import '../widgets/selector_opciones.dart';
import 'formulario_examen.dart';
import 'resultado_examen.dart';

const _ejemplo = Examen('La feria local', 'Matemática', '4.º de primaria', [
  Pregunta(
    1,
    'Una familia preparó 4 canastas con 6 papas cada una. ¿Cuántas papas llevó a la feria?',
    {'A': '10', 'B': '18', 'C': '24', 'D': '30'},
    'C',
    'Hay 4 grupos de 6 papas. En total son 24.',
  ),
]);

class Examenes extends StatefulWidget {
  const Examenes({
    super.key,
    required this.ugel,
    required this.contexto,
    this.perfil,
  });
  final PerfilUgel? perfil;
  final String ugel, contexto;
  @override
  State<Examenes> createState() => _ExamenesState();
}

class _ExamenesState extends State<Examenes> {
  late final gemini = GeminiService(http.Client());
  final curso = TextEditingController(text: 'Matemática');
  final tema = TextEditingController(text: 'Multiplicación en la feria local');
  final formulario = GlobalKey<FormState>();
  String nivel = 'Primaria', grado = '4.º', dificultad = 'Intermedia';
  int cantidad = 10;
  int? paso;
  String? error;
  Examen? examen;
  bool ejemplo = false;
  @override
  void dispose() {
    gemini.cerrar();
    curso.dispose();
    tema.dispose();
    super.dispose();
  }

  void verEjemplo() {
    FocusScope.of(context).unfocus();
    setState(() {
      ejemplo = true;
      examen = _ejemplo;
      error = null;
    });
  }

  Future<void> generar() async {
    if (paso != null || !formulario.currentState!.validate()) return;
    if (curso.text.trim().isEmpty || tema.text.trim().isEmpty) {
      setState(() => error = 'Completa el curso y el tema del examen.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      error = null;
      ejemplo = false;
      paso = 0;
    });
    try {
      final resultado = await gemini.generar(
        solicitud: {
          'ugel': widget.ugel,
          'contexto': widget.contexto,
          'nivel': nivel,
          'grado': '$grado de ${nivel.toLowerCase()}',
          'curso': curso.text.trim(),
          'tema': tema.text.trim(),
          'dificultad': dificultad,
        },
        cantidad: cantidad,
        progreso: (i) {
          if (mounted) setState(() => paso = i);
        },
      );
      if (!mounted) return;
      setState(() => paso = ProgresoGeneracion.examen.length);
      if (!MediaQuery.disableAnimationsOf(context)) {
        await Future<void>.delayed(const Duration(milliseconds: 340));
      }
      if (mounted) setState(() => examen = resultado);
    } on ErrorGemini catch (e) {
      if (mounted) setState(() => error = e.mensaje);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'No pudimos terminar el examen. Intenta de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => paso = null);
    }
  }

  TextFormField campo(
    String nombre,
    TextEditingController control,
    IconData icono,
  ) => TextFormField(
    controller: control,
    decoration: InputDecoration(labelText: nombre, prefixIcon: Icon(icono)),
    validator: (v) =>
        v == null || v.trim().isEmpty ? 'Completa este campo.' : null,
  );
  Widget formularioLocal() => FormularioExamen(
    ugel: widget.ugel,
    perfil: widget.perfil,
    ejemplo: (cerrar) => _VistaEjemplo(
      ugel: widget.ugel,
      resultado: ResultadoExamen(
        _ejemplo,
        widget.ugel,
        ejemplo: true,
        otro: cerrar,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (claveGemini.isEmpty) return formularioLocal();
    final resultado = examen;
    if (resultado != null) {
      final vista = ResultadoExamen(
        resultado,
        widget.ugel,
        ejemplo: ejemplo,
        otro: () => setState(() => examen = null),
      );
      if (ejemplo) {
        return _VistaEjemplo(ugel: widget.ugel, resultado: vista);
      }
      return EntradaSuave(child: vista);
    }
    if (paso != null) {
      return EntradaSuave(
        key: const ValueKey('agentes'),
        child: ProgresoGeneracion(
          titulo: 'Preparando tu examen',
          detalle: '${widget.ugel} · $cantidad preguntas',
          paso: paso,
        ),
      );
    }
    final t = Theme.of(context);
    final mostrarAviso = error != null || claveGemini.isEmpty;
    return Form(
      key: formulario,
      child: ContenidoPagina([
        Portada('Nuevo examen', widget.ugel),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(
            context,
            rutaSuave(
              context,
              (_) => Scaffold(
                appBar: AppBar(title: const Text('Exámenes')),
                body: formularioLocal(),
              ),
            ),
          ),
          icon: const Icon(Icons.school_outlined),
          label: const Text('Planificar por grados sin conexión'),
        ),
        if (mostrarAviso)
          AvisoGeneracion(
            error: error,
            reintentar: generar,
            etiqueta: 'Ver examen de ejemplo',
            abrirEjemplo: verEjemplo,
          ),
        if (widget.perfil?.aJson().isNotEmpty == true)
          AccesoPerfil(widget.perfil!)
        else if (widget.contexto.isNotEmpty)
          const Text('Personalizado con datos de tu UGEL'),
        SelectorOpciones(
          'Nivel',
          gradosParaExamen.keys.toList(),
          nivel,
          (v) => setState(() {
            nivel = v;
            grado = gradosParaExamen[v]!.first;
          }),
        ),
        SelectorOpciones(
          nivel == 'Inicial' ? 'Edad' : 'Grado',
          gradosParaExamen[nivel]!,
          grado,
          (v) => setState(() => grado = v),
        ),
        campo('Curso', curso, Icons.menu_book_rounded),
        campo('Tema', tema, Icons.lightbulb_outline_rounded),
        SelectorOpciones(
          'Dificultad',
          ['Básica', 'Intermedia', 'Avanzada'],
          dificultad,
          (v) => setState(() => dificultad = v),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Preguntas', style: t.textTheme.titleMedium),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Quitar cinco preguntas',
                      onPressed: cantidad > 5
                          ? () => setState(() => cantidad -= 5)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                    ),
                    AnimatedSwitcher(
                      duration: tiempo(context),
                      child: Text(
                        '$cantidad',
                        key: ValueKey(cantidad),
                        style: t.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Añadir cinco preguntas',
                      onPressed: cantidad < 15
                          ? () => setState(() => cantidad += 5)
                          : null,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        AccionPrincipal(
          error == null ? 'Generar examen' : 'Reintentar generación',
          Icons.auto_awesome_rounded,
          degradado: true,
          alPulsar: claveGemini.isEmpty ? null : generar,
        ),
        if (!mostrarAviso)
          TextButton(
            onPressed: verEjemplo,
            child: const Text('Ver examen de ejemplo'),
          ),
      ]),
    );
  }
}

// Solo anima la explicación del ejemplo local. La generación usa el avance real.
class _VistaEjemplo extends StatefulWidget {
  const _VistaEjemplo({required this.ugel, required this.resultado});
  final String ugel;
  final Widget resultado;

  @override
  State<_VistaEjemplo> createState() => _VistaEjemploState();
}

class _VistaEjemploState extends State<_VistaEjemplo>
    with SingleTickerProviderStateMixin {
  // Un segundo por agente y un instante para ver el último visto bueno.
  late final recorrido = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: ProgresoGeneracion.examen.length * 1000 + 340,
    ),
  )..addListener(actualizarPaso);
  int paso = 0;

  void actualizarPaso() {
    final siguiente = recorrido.lastElapsedDuration?.inSeconds ?? 0;
    if (paso != siguiente || recorrido.isCompleted) {
      setState(() => paso = siguiente);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (recorrido.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      recorrido.value = 1;
    } else if (recorrido.isDismissed) {
      recorrido.forward();
    }
  }

  @override
  void dispose() {
    recorrido.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (recorrido.isCompleted) return EntradaSuave(child: widget.resultado);
    return Column(
      children: [
        Expanded(
          child: ProgresoGeneracion(
            titulo: 'Así se prepara un examen',
            detalle: '${widget.ugel} · La feria local',
            ejemplo: true,
            paso: paso,
          ),
        ),
        TextButton(
          onPressed: () => recorrido.value = 1,
          child: const Text('Saltar al resultado'),
        ),
      ],
    );
  }
}
