import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../data/areas_curriculares.dart';
import '../data/grados.dart';
import '../data/temas_examen.dart';
import '../models/aula.dart';
import '../models/temario.dart';
import '../models/perfil_ugel.dart';
import '../services/temario_pdf.dart';
import '../services/ia.dart';
import '../widgets/controles.dart';
import '../widgets/pagina.dart';
import '../widgets/resumen_perfil.dart';
import '../widgets/transiciones.dart';

class Temarios extends StatelessWidget {
  const Temarios(this.aula, this.perfil, {super.key});
  final Aula aula;
  final PerfilUgel perfil;
  @override
  Widget build(BuildContext context) {
    final registros = aula.lista('asesorias');
    void abrir([Registro? existente]) => Navigator.push(
      context,
      rutaSuave(context, (_) => _Asesoria(aula, perfil, existente)),
    );
    return ContenidoPagina([
      Portada('Asesoría de temario', aula.ugel, breve: true),
      const Text(
        'Elige un área y una meta para recibir una propuesta semanal que puedas adaptar a tu comunidad.',
      ),
      Agregar('Nueva asesoría', abrir),
      if (perfil.aJson().isNotEmpty) AccesoPerfil(perfil),
      if (registros.isNotEmpty)
        Text('Mis sugerencias', style: Theme.of(context).textTheme.titleLarge),
      for (final item in registros)
        Card(
          child: ListTile(
            title: Text(item['tema']),
            subtitle: Text(
              '${item["curso"]} · ${item["grado"]} de ${item["nivel"]}',
            ),
            onTap: () => abrir(item),
            trailing: IconButton(
              tooltip: 'Eliminar asesoría',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirmarBorrado(context, item['tema'])) {
                  try {
                    await aula.quitar('asesorias', item['id']);
                  } catch (_) {
                    if (context.mounted) {
                      avisar(context, 'No se pudo eliminar.');
                    }
                  }
                }
              },
            ),
          ),
        ),
    ]);
  }
}

class _Asesoria extends StatefulWidget {
  const _Asesoria(this.aula, this.perfil, this.registro);
  final Aula aula;
  final PerfilUgel perfil;
  final Registro? registro;
  @override
  State<_Asesoria> createState() => _AsesoriaState();
}

class _AsesoriaState extends State<_Asesoria> {
  PerfilUgel get p => widget.perfil;
  late final id = widget.registro?['id'] ?? identificador();
  late String nivel, grado, curso;
  late int semanas;
  late bool segunda;
  late final TextEditingController tema;
  final actividades = <TextEditingController>[];
  List<String> get cursos =>
      areasParaGrados(nivel, [grado], castellanoComoSegundaLengua: segunda);
  List<String> get ideas => ideasDeTema(nivel, [grado], curso);
  @override
  void initState() {
    super.initState();
    final r = widget.registro;
    competenciaIA = r?['competenciaIA'];
    nivel = r?['nivel'] ?? p.grados.keys.firstOrNull ?? 'Primaria';
    grado =
        r?['grado'] ??
        p.grados[nivel]?.firstOrNull ??
        gradosPorNivel[nivel]!.first;
    segunda =
        r?['segunda'] ??
        (p.bilingue == true || p.lengua.isNotEmpty && p.lengua != 'Castellano');
    curso = r?['curso'] ?? 'Ciencia y Tecnología';
    semanas = r?['semanas'] ?? 4;
    tema = TextEditingController(text: r?['tema'] ?? ideas.first);
    for (final v in r?['actividades'] ?? []) {
      actividades.add(TextEditingController(text: v));
    }
  }

  void limpiar() {
    for (final c in actividades) {
      c.dispose();
    }
    actividades.clear();
    competenciaIA = null;
  }

  @override
  void dispose() {
    limpiar();
    tema.dispose();
    super.dispose();
  }

  void cambiar(VoidCallback hacer) {
    setState(() {
      hacer();
      if (!cursos.contains(curso)) curso = cursos.first;
      tema.text = ideas.first;
      limpiar();
    });
  }

  String get localidad => p.zona.trim().isEmpty
      ? 'la comunidad educativa de ${widget.aula.ugel}'
      : p.zona.trim().split('\n').last;
  String get meta =>
      competenciaIA ??
      switch (curso) {
        'Matemática' => 'Representar y resolver una situación de la comunidad con estrategias matemáticas.',
        'Comunicación' ||
        'Castellano como segunda lengua' ||
        'Inglés como lengua extranjera' =>
          'Comprender y comunicar ideas adaptando el lenguaje al destinatario.',
        'Ciencia y Tecnología' => 'Explorar una pregunta del entorno, recoger evidencias y explicar lo observado.',
        'Arte y Cultura' => 'Crear una producción que dialogue con expresiones culturales de la localidad.',
        'Educación Física' || 'Psicomotriz' =>
          'Explorar movimientos y participar en una actividad cooperativa.',
        _ => 'Relacionar el tema con una situación de la localidad y justificar una propuesta.',
      };
  String get producto => switch (curso) {
    'Matemática' => 'un problema con cantidades de una feria peruana, su operación y el resultado',
    'Comunicación' => 'un relato breve de la tradición oral de la comunidad',
    'Ciencia y Tecnología' =>
      'un registro de observaciones del agua o del suelo local',
    'Ciencias Sociales' =>
      'una línea de tiempo de hechos de la localidad con sus fuentes',
    'Arte y Cultura' => 'un boceto inspirado en los colores del paisaje',
    'Educación para el Trabajo' =>
      'un prototipo elaborado con materiales reutilizables',
    'Educación Física' ||
    'Psicomotriz' => 'un juego cooperativo con reglas acordadas',
    _ => 'una presentación sobre una situación del entorno y una posible respuesta',
  };
  bool enCurso = false;
  bool usarGemini = ia.disponible;
  String? competenciaIA;

  Future<void> sugerir() async {
    if (tema.text.trim().isEmpty) {
      avisar(context, 'Elige o escribe un tema.');
      return;
    }
    FocusScope.of(context).unfocus();
    if (enCurso) return;
    final temaClase = tema.text.trim();
    if (usarGemini) {
      setState(() => enCurso = true);
      try {
        final sugerencia = await ia.planificar(
          widget.aula.ugel,
          p,
          nivel,
          grado,
          curso,
          temaClase,
          semanas,
        );
        if (!mounted) return;
        setState(() {
          limpiar();
          competenciaIA = sugerencia.unidades
              .map((u) => u.competencia)
              .toSet()
              .join(' · ');
          for (final u in sugerencia.unidades) {
            for (final s in u.semanas) {
              actividades.add(
                TextEditingController(
                  text: '${u.titulo} · ${s.contenido}\n${s.actividad}',
                ),
              );
            }
          }
        });
      } on ErrorGemini catch (e) {
        if (mounted) avisar(context, e.mensaje);
      } finally {
        if (mounted) setState(() => enCurso = false);
      }
      return;
    }
    final oral =
        nivel == 'Inicial' ||
        nivel == 'Primaria' && ['1.º', '2.º'].contains(grado);
    final entorno = localidad.characters.take(130).toString();
    final guia = [
      'Exploren «$temaClase» con una pregunta sobre el entorno. Referencia local · $entorno.',
      'En parejas, comparen dos ejemplos de «$temaClase» y registren una diferencia.',
      'Construyan $producto. Relaciónenlo con «$temaClase».',
      'Compartan lo aprendido y formulen una pregunta que aún quieran resolver.',
      'Recojan un ejemplo distinto en casa y compárenlo con el trabajado en clase.',
      'Organicen las ideas en un mural y revisen el trabajo con otro grupo.',
      'Propongan una aplicación de lo aprendido a la vida diaria de la escuela.',
      'Presenten el trabajo y expliquen qué mejorarían en una segunda versión.',
    ];
    setState(() {
      limpiar();
      for (int i = 0; i < semanas; i++) {
        final texto = [
          guia[i],
          if (i == 0 && p.bilingue == true)
            'Permite participar en ${p.lenguaCompleta.isEmpty ? "la lengua de la comunidad" : p.lenguaCompleta} y en castellano.',
          if (i == 0 && p.estudiantes.isNotEmpty)
            'Considera las necesidades del grupo registradas en el perfil.',
          if (i == 0 && p.logros[curso] == 'Inicio')
            'Modela primero un ejemplo paso a paso.',
          if (i == 0 && p.fuentes.isNotEmpty) 'Contrasta la actividad con el documento local registrado en la UGEL.',
          if (i == 0 && p.internet == false)
            'Trabajen sin conexión, con materiales de la zona.',
          if (i == 0 && p.impresora == false) 'Usa la pizarra y cuadernos.',
          if (i == 0 && ['Multigrado', 'Unidocente'].contains(p.tipo))
            'Alterna grupos autónomos y guiados por grado.',
          if (i == semanas - 1 && i < 2) 'Como evidencia, preparen $producto.',
          if (i == semanas - 1 && p.refuerzos.isNotEmpty)
            'Repasen ${p.refuerzos.first}.',
          if (i == semanas - 1 && p.minutos != null)
            'Reserva ${p.minutos} minutos para evaluar.',
          if (oral)
            'La docente lee y el grupo responde con dibujos o de forma oral.',
        ].join(' ');
        actividades.add(TextEditingController(text: texto));
      }
    });
  }

  Temario get plan =>
      Temario(tema.text.trim(), curso, '$grado de ${nivel.toLowerCase()}', [
        Unidad('Propuesta para ${widget.aula.ugel}', meta, [
          for (final (i, c) in actividades.indexed)
            Semana(i + 1, '$curso · ${tema.text.trim()}', c.text.trim()),
        ]),
      ]);
  Future<void> accion(String tipo) async {
    if (tema.text.trim().isEmpty ||
        actividades.any((c) => c.text.trim().isEmpty)) {
      avisar(context, 'Completa el tema y las semanas.');
      return;
    }
    try {
      if (tipo == 'PDF') {
        await Printing.sharePdf(
          bytes: await crearPdfTemario(plan, widget.aula.ugel),
          filename: 'Asesoría - $grado.pdf',
        );
      } else if (tipo == 'Copiar') {
        await Clipboard.setData(
          ClipboardData(text: plan.paraCopiar(widget.aula.ugel)),
        );
        if (mounted) avisar(context, 'Sugerencia copiada.');
      } else {
        await widget.aula.registrar('asesorias', {
          'id': id,
          'grado': grado,
          'nivel': nivel,
          'curso': curso,
          'tema': tema.text.trim(),
          'semanas': semanas,
          'segunda': segunda,
          'competenciaIA': ?competenciaIA,
          'actividades': [for (final c in actividades) c.text.trim()],
        });
        if (mounted) Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) avisar(context, 'No se pudo completar la acción.');
    }
  }

  @override
  Widget build(BuildContext context) => Pagina(
    'Asesoría de temario',
    enCurso
        ? [
            const LinearProgressIndicator(),
            const Text('Gemini está preparando el temario…'),
          ]
        : [
            listaOpciones(
              'Nivel',
              gradosPorNivel.keys.toList(),
              nivel,
              (v) => cambiar(() {
                nivel = v;
                grado = gradosPorNivel[v]!.first;
              }),
            ),
            listaOpciones(
              'Grado o edad',
              gradosPorNivel[nivel]!,
              grado,
              (v) => cambiar(() => grado = v),
            ),
            if (nivel != 'Inicial' || grado == '5 años')
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: segunda,
                onChanged: (v) => cambiar(() => segunda = v == true),
                title: const Text('Castellano como segunda lengua'),
              ),
            listaOpciones(
              'Curso',
              cursos,
              curso,
              (v) => cambiar(() => curso = v),
            ),
            TextField(
              controller: tema,
              decoration: const InputDecoration(labelText: 'Tema o meta'),
              maxLines: 2,
              minLines: 1,
              maxLength: 120,
              onChanged: (_) {
                if (actividades.isNotEmpty) setState(limpiar);
              },
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final idea in {...ideas, ...p.refuerzos})
                  ActionChip(
                    label: Text(idea, overflow: TextOverflow.ellipsis),
                    onPressed: () => setState(() {
                      tema.text = idea;
                      limpiar();
                    }),
                  ),
              ],
            ),
            listaOpciones(
              'Semanas',
              [for (int i = 1; i <= 8; i++) '$i'],
              '$semanas',
              (v) => setState(() {
                semanas = int.parse(v);
                limpiar();
              }),
            ),
            if (ia.disponible)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sugerir con Gemini'),
                subtitle: usarGemini ? const Text(avisoIA) : null,
                value: usarGemini,
                onChanged: (v) => setState(() => usarGemini = v),
              ),
            FilledButton.icon(
              icon: const Icon(Icons.tips_and_updates_outlined),
              label: Text(
                actividades.isEmpty ? 'Sugerir temario' : 'Rehacer sugerencia',
              ),
              onPressed: sugerir,
            ),
            if (actividades.isNotEmpty) ...[
              Text(
                competenciaIA == null
                    ? 'Propuesta editable'
                    : 'Propuesta editable · Gemini',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(meta),
              for (final (i, c) in actividades.indexed)
                TextField(
                  controller: c,
                  minLines: 3,
                  maxLines: 9,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: 'Semana ${i + 1}',
                    alignLabelWithHint: true,
                  ),
                ),
              FilledButton(
                onPressed: () => accion('Guardar'),
                child: const Text('Guardar asesoría'),
              ),
              Wrap(
                alignment: WrapAlignment.spaceEvenly,
                children: [
                  for (final tipo in ['Copiar', 'PDF'])
                    TextButton.icon(
                      onPressed: () => accion(tipo),
                      icon: Icon(
                        tipo == 'PDF'
                            ? Icons.picture_as_pdf_outlined
                            : Icons.copy_rounded,
                      ),
                      label: Text(tipo),
                    ),
                ],
              ),
            ],
          ],
  );
}
