import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/grados.dart';
import '../models/borrador_perfil.dart';
import '../models/ugel.dart';
import '../services/almacenamiento.dart';
import '../services/ia.dart';
import '../widgets/accion_principal.dart';
import '../widgets/refuerzos_perfil.dart';
import '../widgets/resumen_perfil.dart';
import 'borrador_local.dart';

class EspacioUgel extends StatefulWidget {
  const EspacioUgel(this.ugel, this.almacen, {super.key});
  final Ugel ugel;
  final Almacenamiento almacen;
  @override
  State<EspacioUgel> createState() => _EspacioUgelState();
}

class _EspacioUgelState extends State<EspacioUgel> with WidgetsBindingObserver {
  late final p = widget.almacen.leer(widget.ugel.id);
  late final zona = TextEditingController(text: p.zona);
  late final grupo = TextEditingController(text: p.estudiantes);
  late bool persistente = widget.almacen.persistente;
  bool guardado = false;
  bool pendiente = false;
  bool saliendo = false;
  Timer? demora;
  int revision = 0;
  Future<void>? escritura;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && demora?.isActive == true) {
      guardar();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    demora?.cancel();
    zona.dispose();
    grupo.dispose();
    super.dispose();
  }

  void cambiar(VoidCallback editar) {
    demora?.cancel();
    setState(() {
      editar();
      revision++;
      pendiente = true;
      guardado = false;
    });
    if (p.error == null) {
      demora = Timer(const Duration(milliseconds: 350), guardar);
    }
  }

  // Serializar escrituras para que una respuesta lenta no reemplace la última edición.
  Future<void> guardar() async {
    demora?.cancel();
    final anterior = escritura;
    final version = revision;
    if (anterior != null) await anterior;
    if (!mounted ||
        version != revision ||
        p.error != null ||
        guardado && persistente) {
      return;
    }
    final operacion = widget.almacen.guardar(widget.ugel.id, p).then((ok) {
      if (!mounted || version != revision) return;
      setState(() {
        persistente = ok;
        guardado = true;
        pendiente = false;
      });
    });
    escritura = operacion;
    await operacion;
    if (identical(operacion, escritura)) escritura = null;
  }

  Future<void> volver() async {
    if (saliendo) return;
    saliendo = true;
    FocusScope.of(context).unfocus();
    if (p.error == null) {
      await guardar();
      if (!mounted) return;
      if (pendiente) {
        saliendo = false;
        return;
      }
    } else {
      final descartar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Hay datos por corregir'),
          content: Text(
            '${p.error}\n\nSi sales ahora, se conservará la última versión guardada.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Descartar cambios'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Corregir'),
            ),
          ],
        ),
      );
      if (!mounted || descartar != true) {
        saliendo = false;
        return;
      }
    }
    Navigator.pop(context);
  }

  bool consultando = false;
  Future<void> borrador({bool conIA = false}) async {
    FocusScope.of(context).unfocus();
    if (consultando) return;
    var propuesta = BorradorPerfil.preparar(widget.ugel, p);
    if (conIA) {
      final actual = revision;
      setState(() => consultando = true);
      try {
        propuesta = await ia.borrador(
          '${widget.ugel.nombre} · ${widget.ugel.region}',
          p,
        );
        if (!mounted) return;
        if (revision != actual) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('El perfil cambió. Vuelve a pedir el borrador.'),
            ),
          );
          return;
        }
      } on ErrorGemini catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.mensaje)));
        }
        return;
      } finally {
        if (mounted) setState(() => consultando = false);
      }
    }
    final resultado = await Navigator.push<BorradorPerfil>(
      context,
      MaterialPageRoute(builder: (_) => BorradorLocal(propuesta, conIA: conIA)),
    );
    if (!mounted || resultado == null) return;
    cambiar(() {
      zona.text = p.zona = resultado.zona;
      grupo.text = p.estudiantes = resultado.estudiantes;
      p.refuerzos
        ..clear()
        ..addAll(resultado.refuerzos);
    });
    await guardar();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Borrador aplicado al perfil.')),
    );
  }

  Widget bloque(
    int indice,
    String titulo,
    IconData icono,
    List<Widget> campos, {
    String? aviso,
  }) {
    final c = Theme.of(context).colorScheme;
    final completados = p.avances
        .skip(indice * 2)
        .take(2)
        .where((v) => v)
        .length;
    final listo = completados == 2;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          key: ValueKey('apartado-$indice'),
          initiallyExpanded: indice == 0,
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          leading: CircleAvatar(
            radius: 19,
            backgroundColor: c.secondaryContainer,
            child: Icon(
              listo ? Icons.check_rounded : icono,
              size: 21,
              color: c.onSecondaryContainer,
            ),
          ),
          title: Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text(
            aviso != null
                ? 'Revisa los datos'
                : listo
                ? 'Completo'
                : '$completados de 2 apartados',
            style: Theme.of(context).textTheme.bodySmall!.copyWith(
              color: aviso != null
                  ? c.error
                  : listo
                  ? c.secondary
                  : c.onSurfaceVariant,
            ),
          ),
          children: [
            for (final campo in campos)
              Padding(padding: const EdgeInsets.only(top: 12), child: campo),
          ],
        ),
      ),
    );
  }

  Widget descripcion(
    String nombre,
    String etiqueta,
    String pista,
    TextEditingController control,
    ValueChanged<String> asignar,
  ) {
    return TextField(
      key: ValueKey(nombre),
      controller: control,
      minLines: 3,
      maxLines: 8,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (v) => cambiar(() => asignar(v)),
      decoration: InputDecoration(
        labelText: etiqueta,
        hintText: pista,
        hintMaxLines: 4,
        alignLabelWithHint: true,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        counterText: '${control.text.characters.length} caracteres',
      ),
    );
  }

  Widget numero(
    String nombre,
    String etiqueta,
    int? valor,
    ValueChanged<int?> asignar, {
    int digitos = 5,
    String? unidad,
  }) {
    return TextFormField(
      key: ValueKey(nombre),
      initialValue: valor?.toString() ?? '',
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(digitos),
      ],
      decoration: InputDecoration(labelText: etiqueta, suffixText: unidad),
      onChanged: (v) => cambiar(() => asignar(int.tryParse(v))),
    );
  }

  Widget opciones(
    String titulo,
    List<String> opciones,
    String seleccion,
    ValueChanged<String> asignar,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 2,
          children: [
            for (final opcion in opciones)
              ChoiceChip(
                label: Text(opcion),
                selected: seleccion == opcion,
                onSelected: (v) => cambiar(() => asignar(v ? opcion : '')),
              ),
          ],
        ),
      ],
    );
  }

  Widget respuesta(
    String titulo,
    bool? seleccion,
    ValueChanged<bool?> asignar,
  ) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Text(titulo),
        Wrap(
          spacing: 6,
          children: [
            for (final opcion in [true, false])
              ChoiceChip(
                key: ValueKey('$titulo-$opcion'),
                label: Text(opcion ? 'Sí' : 'No'),
                selected: seleccion == opcion,
                showCheckmark: false,
                onSelected: (v) => cambiar(() => asignar(v ? opcion : null)),
              ),
          ],
        ),
      ],
    );
  }

  Widget ciclos() {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Marca todos los grados que atiendes. Puedes combinar niveles.',
        ),
        for (final nivel in ciclosPorNivel.entries) ...[
          const SizedBox(height: 14),
          Text(
            nivel.value.length == 1
                ? '${nivel.key} · Ciclo ${nivel.value.keys.first}'
                : nivel.key,
            style: t.titleMedium!.copyWith(
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
          for (final ciclo in nivel.value.entries)
            Row(
              children: [
                if (nivel.value.length > 1)
                  SizedBox(
                    width: 82,
                    child: Text('Ciclo ${ciclo.key}', style: t.labelMedium),
                  ),
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final grado in ciclo.value)
                        FilterChip(
                          key: ValueKey('${nivel.key}-$grado'),
                          label: Text(
                            grado,
                            semanticsLabel:
                                '${nivel.key}, ciclo ${ciclo.key}, $grado',
                          ),
                          selected:
                              p.grados[nivel.key]?.contains(grado) ?? false,
                          onSelected: (marcado) => cambiar(() {
                            final elegidos = p.grados.putIfAbsent(
                              nivel.key,
                              () => <String>{},
                            );
                            if (marcado) {
                              elegidos.add(grado);
                            } else {
                              elegidos.remove(grado);
                            }
                          }),
                        ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final error = p.error;
    return PopScope(
      canPop: !pendiente,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) volver();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('Espacio de la UGEL'),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CabeceraPerfil(widget.ugel, p),
                      const SizedBox(height: 12),
                      if (ia.disponible) ...[
                        const Text(avisoIA),
                        FilledButton.icon(
                          onPressed: error == null && !consultando
                              ? () => borrador(conIA: true)
                              : null,
                          icon: const Icon(Icons.auto_awesome),
                          label: Text(
                            consultando
                                ? 'Preparando borrador…'
                                : 'Generar sugerencia con IA',
                          ),
                        ),
                      ],
                      OutlinedButton.icon(
                        icon: const Icon(Icons.edit_note_rounded),
                        label: const Text('Preparar borrador local'),
                        onPressed: error == null ? borrador : null,
                      ),
                      const SizedBox(height: 12),
                      bloque(
                        0,
                        'Zona y estudiantes',
                        Icons.landscape_outlined,
                        [
                          const Text(
                            'Describe al grupo sin incluir nombres ni datos personales.',
                          ),
                          descripcion(
                            'zona',
                            'Contexto de la zona',
                            'Geografía, actividades económicas y vida de la comunidad.',
                            zona,
                            (v) => p.zona = v,
                          ),
                          descripcion(
                            'estudiantes',
                            'Contexto de los estudiantes',
                            'Condiciones de aprendizaje, asistencia y dificultades.',
                            grupo,
                            (v) => p.estudiantes = v,
                          ),
                        ],
                      ),
                      bloque(1, 'Matrícula y edades', Icons.groups_outlined, [
                        numero(
                          'total',
                          'Total de estudiantes',
                          p.total,
                          (v) => p.total = v,
                        ),
                        const Text('Por nivel, si lo conoces'),
                        for (final nivel in ciclosPorNivel.keys)
                          numero('total-$nivel', nivel, p.porNivel[nivel], (v) {
                            if (v == null) {
                              p.porNivel.remove(nivel);
                            } else {
                              p.porNivel[nivel] = v;
                            }
                          }),
                        if (p.porNivel.isNotEmpty)
                          Text('Suma por niveles · ${p.sumaNiveles}'),
                        Text('Edades en años', style: t.textTheme.titleMedium),
                        Row(
                          children: [
                            Expanded(
                              child: numero(
                                'minima',
                                'Mínima',
                                p.edadMinima,
                                (v) => p.edadMinima = v,
                                digitos: 2,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: numero(
                                'maxima',
                                'Máxima',
                                p.edadMaxima,
                                (v) => p.edadMaxima = v,
                                digitos: 2,
                              ),
                            ),
                          ],
                        ),
                      ], aviso: p.errorCantidad ?? p.errorEdad),
                      bloque(2, 'Ciclos y grados', Icons.school_outlined, [
                        ciclos(),
                        const Divider(),
                        opciones(
                          'Tipo de institución',
                          ['Unidocente', 'Multigrado', 'Polidocente completo'],
                          p.tipo,
                          (v) => p.tipo = v,
                        ),
                      ]),
                      bloque(3, 'Lengua y recursos', Icons.translate_rounded, [
                        opciones(
                          'Lengua materna predominante',
                          [
                            'Castellano',
                            'Quechua',
                            'Aimara',
                            'Lengua amazónica',
                            'Otra',
                          ],
                          p.lengua,
                          (v) {
                            if (v != p.lengua) p.otraLengua = '';
                            p.lengua = v;
                          },
                        ),
                        if (p.especificarLengua)
                          TextFormField(
                            key: ValueKey(p.lengua),
                            initialValue: p.otraLengua,
                            decoration: const InputDecoration(
                              labelText: 'Nombre de la lengua',
                            ),
                            onChanged: (v) => cambiar(() => p.otraLengua = v),
                          ),
                        respuesta(
                          'Educación intercultural bilingüe',
                          p.bilingue,
                          (v) => p.bilingue = v,
                        ),
                        const Divider(),
                        Text(
                          'Recursos disponibles',
                          style: t.textTheme.titleMedium,
                        ),
                        respuesta(
                          'Internet',
                          p.internet,
                          (v) => p.internet = v,
                        ),
                        respuesta(
                          'Electricidad',
                          p.electricidad,
                          (v) => p.electricidad = v,
                        ),
                        respuesta(
                          'Impresora o fotocopiadora',
                          p.impresora,
                          (v) => p.impresora = v,
                        ),
                      ]),
                      bloque(
                        4,
                        'Refuerzos y logros',
                        Icons.trending_up_rounded,
                        [RefuerzosPerfil(p, cambiar)],
                      ),
                      bloque(
                        5,
                        'Fuentes y tiempo',
                        Icons.library_books_outlined,
                        [
                          const Text(
                            'Pega un fragmento o escribe una lista de documentos de tu UGEL.',
                          ),
                          TextFormField(
                            key: const ValueKey('fuentes'),
                            initialValue: p.fuentes,
                            minLines: 4,
                            maxLines: 10,
                            decoration: const InputDecoration(
                              labelText: 'Fuentes y documentos',
                              hintText: 'Por ejemplo, currículo regional.',
                              hintMaxLines: 2,
                              alignLabelWithHint: true,
                            ),
                            onChanged: (v) => cambiar(() => p.fuentes = v),
                          ),
                          numero(
                            'minutos',
                            'Tiempo de evaluación',
                            p.minutos,
                            (v) => p.minutos = v,
                            digitos: 4,
                            unidad: 'min',
                          ),
                        ],
                        aviso: p.errorTiempo,
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      error ??
                          (persistente
                              ? 'Guardado automático en este dispositivo.'
                              : 'Solo en esta sesión. No se pudo guardar en el dispositivo.'),
                      textAlign: TextAlign.center,
                      style: t.textTheme.bodySmall!.copyWith(
                        color: error != null || !persistente
                            ? t.colorScheme.error
                            : t.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    AccionPrincipal(
                      guardado
                          ? (persistente
                                ? 'Perfil guardado'
                                : 'Guardado en sesión')
                          : 'Guardar perfil',
                      guardado
                          ? Icons.check_circle_rounded
                          : Icons.save_outlined,
                      key: const ValueKey('guardarPerfil'),
                      degradado: true,
                      confirmada: guardado,
                      alPulsar: error != null
                          ? null
                          : () {
                              FocusScope.of(context).unfocus();
                              guardar();
                            },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
