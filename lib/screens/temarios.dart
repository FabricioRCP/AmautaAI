import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../data/grados.dart';
import '../models/perfil_ugel.dart';
import '../widgets/resumen_perfil.dart';
import '../data/temario_ejemplo.dart';
import '../models/temario.dart';
import '../services/gemini_service.dart';
import '../services/temario_pdf.dart';
import '../widgets/accion_principal.dart';
import '../widgets/aviso.dart';
import '../widgets/transiciones.dart';
import '../widgets/barra_resultado.dart';
import '../widgets/indicador_agente.dart';
import '../widgets/pagina.dart';
import '../widgets/selector_opciones.dart';

class Temarios extends StatefulWidget {
  const Temarios({
    super.key,
    required this.ugel,
    required this.contexto,
    this.perfil,
  });
  final PerfilUgel? perfil;
  final String ugel, contexto;
  @override
  State<Temarios> createState() => _TemariosState();
}

class _TemariosState extends State<Temarios> {
  final curso = TextEditingController(text: 'Ciencia y Tecnología');
  late final servicio = GeminiService(http.Client());
  String nivel = 'Primaria', grado = '5.º', periodo = 'Semanas';
  int cantidad = 4;
  bool cargando = false, ejemplo = false, exportando = false;
  String? error;
  Temario? plan;
  @override
  void dispose() {
    curso.dispose();
    servicio.cerrar();
    super.dispose();
  }

  void verEjemplo() {
    FocusScope.of(context).unfocus();
    setState(() {
      ejemplo = true;
      plan = temarioEjemplo;
      error = null;
    });
  }

  Future<void> generar() async {
    if (cargando) return;
    if (curso.text.trim().isEmpty) {
      aviso('Escribe el nombre del curso.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      cargando = true;
      error = null;
      ejemplo = false;
    });
    try {
      final generado = await servicio.planificar(
        ugel: widget.ugel,
        contexto: widget.contexto,
        nivel: nivel,
        grado: '$grado de ${nivel.toLowerCase()}',
        curso: curso.text.trim(),
        semanas: periodo == 'Semanas' ? cantidad : cantidad * 8,
      );
      if (mounted) setState(() => plan = generado);
    } on ErrorGemini catch (e) {
      if (mounted) setState(() => error = e.mensaje);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'No pudimos preparar el temario. Intenta de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  void aviso(String mensaje) {
    if (mounted) mostrarAvisoResultado(context, mensaje);
  }

  Future<void> copiar() async {
    try {
      await Clipboard.setData(
        ClipboardData(text: plan!.paraCopiar(widget.ugel)),
      );
      aviso('Temario copiado.');
    } catch (_) {
      aviso('No se pudo copiar. Comprueba el permiso del portapapeles.');
    }
  }

  Future<void> exportar() async {
    if (exportando) return;
    setState(() => exportando = true);
    try {
      final bytes = await crearPdfTemario(plan!, widget.ugel);
      if (mounted) {
        await Printing.sharePdf(bytes: bytes, filename: 'Amauta - temario.pdf');
      }
    } catch (_) {
      aviso('No se pudo exportar el PDF. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => exportando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resultado = plan;
    if (cargando) {
      return EntradaSuave(
        key: const ValueKey('planificador'),
        child: ProgresoGeneracion(
          titulo: 'Preparando tu temario',
          detalle: '${widget.ugel} · ${curso.text.trim()}',
        ),
      );
    }
    if (resultado != null) {
      return EntradaSuave(
        child: Column(
          children: [
            Expanded(
              child: ContenidoPagina([
                if (ejemplo) const Text('Datos de demostración'),
                Portada(
                  resultado.titulo,
                  '${widget.ugel} · ${resultado.curso} · ${resultado.grado} · ${resultado.duracion}',
                ),
                for (final (i, u) in resultado.unidades.indexed)
                  _UnidadPlan(i + 1, u),
              ]),
            ),
            BarraResultado(
              copiar: copiar,
              exportar: exportar,
              exportando: exportando,
              otro: () => setState(() => plan = null),
            ),
          ],
        ),
      );
    }
    final mostrarAviso = error != null || claveGemini.isEmpty;
    return ContenidoPagina([
      Portada('Nuevo temario', widget.ugel),
      if (widget.perfil?.aJson().isNotEmpty == true)
        AccesoPerfil(widget.perfil!)
      else if (widget.contexto.isNotEmpty)
        const Text('Personalizado con datos de tu UGEL'),
      if (mostrarAviso)
        AvisoGeneracion(
          error: error,
          reintentar: generar,
          etiqueta: 'Ver temario de ejemplo',
          abrirEjemplo: verEjemplo,
        ),
      SelectorOpciones(
        'Nivel',
        gradosPorNivel.keys.toList(),
        nivel,
        (v) => setState(() {
          nivel = v;
          grado = gradosPorNivel[v]!.first;
        }),
      ),
      SelectorOpciones(
        nivel == 'Inicial' ? 'Edad' : 'Grado',
        gradosPorNivel[nivel]!,
        grado,
        (v) => setState(() => grado = v),
      ),
      TextField(
        controller: curso,
        decoration: const InputDecoration(
          labelText: 'Curso',
          prefixIcon: Icon(Icons.menu_book_rounded),
        ),
      ),
      SelectorOpciones('Duración', ['Semanas', 'Bimestres'], periodo, (v) {
        if (v != periodo) {
          setState(() {
            periodo = v;
            cantidad = v == 'Bimestres' ? 1 : 4;
          });
        }
      }),
      DropdownButtonFormField<int>(
        key: ValueKey(periodo),
        initialValue: cantidad,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: 'Número de ${periodo.toLowerCase()}',
          helperText: periodo == 'Bimestres'
              ? 'Para este plan, cada bimestre abarca 8 semanas.'
              : null,
          helperMaxLines: 2,
        ),
        items: [
          for (int i = 1; i <= (periodo == 'Bimestres' ? 4 : 40); i++)
            DropdownMenuItem(value: i, child: Text('$i')),
        ],
        onChanged: (v) => setState(() => cantidad = v!),
      ),
      AccionPrincipal(
        error == null ? 'Generar temario' : 'Reintentar generación',
        Icons.auto_awesome_rounded,
        degradado: true,
        alPulsar: claveGemini.isEmpty ? null : generar,
      ),
      if (!mostrarAviso)
        TextButton(
          onPressed: verEjemplo,
          child: const Text('Ver temario de ejemplo'),
        ),
    ]);
  }
}

class _UnidadPlan extends StatelessWidget {
  const _UnidadPlan(this.numero, this.unidad);
  final int numero;
  final Unidad unidad;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Unidad $numero',
              style: t.textTheme.labelLarge!.copyWith(color: c.primary),
            ),
            Text(unidad.titulo, style: t.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Competencia', style: t.textTheme.labelLarge),
            Text(unidad.competencia),
            const SizedBox(height: 14),
            for (final s in unidad.semanas)
              TweenAnimationBuilder<double>(
                duration: tiempo(context, 360),
                tween: Tween(begin: 0, end: 1),
                builder: (context, valor, child) => CustomPaint(
                  painter: _Tramo(valor, c.secondary, s != unidad.semanas.last),
                  child: child,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 0, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Semana ${s.numero}',
                        style: t.textTheme.labelLarge!.copyWith(
                          color: c.secondary,
                        ),
                      ),
                      Text(s.contenido, style: t.textTheme.titleMedium),
                      Text(s.actividad),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tramo extends CustomPainter {
  const _Tramo(this.progreso, this.color, this.conecta);
  final double progreso;
  final Color color;
  final bool conecta;
  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()
      ..color = color
      ..strokeWidth = 2;
    if (conecta) {
      canvas.drawLine(
        const Offset(6, 10),
        Offset(6, 10 + size.height * progreso),
        pincel,
      );
    }
    canvas.drawCircle(const Offset(6, 10), 5 * progreso, pincel);
  }

  @override
  bool shouldRepaint(_Tramo anterior) =>
      progreso != anterior.progreso ||
      color != anterior.color ||
      conecta != anterior.conecta;
}
