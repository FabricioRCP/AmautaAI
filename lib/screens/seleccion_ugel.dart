import 'package:material_ui/material_ui.dart';

import '../data/ugel.dart';
import '../models/ugel.dart';
import '../widgets/accion_principal.dart';
import '../widgets/aviso.dart';
import '../widgets/transiciones.dart';
import '../widgets/pagina.dart';
import 'menu.dart';

class SeleccionUgel extends StatefulWidget {
  const SeleccionUgel({
    super.key,
    required this.alCambiarTema,
    required this.directorio,
  });
  final ValueChanged<bool> alCambiarTema;
  final DirectorioUgel directorio;

  @override
  State<SeleccionUgel> createState() => _SeleccionUgelState();
}

class _SeleccionUgelState extends State<SeleccionUgel> {
  final buscador = TextEditingController();
  final focoBusqueda = FocusNode();
  final desplazamiento = ScrollController();
  Ugel? elegida;
  String? region;
  bool abriendo = false;
  bool soloSesion = false;

  Future<void> irAlBuscador() async {
    if (MediaQuery.disableAnimationsOf(context)) {
      desplazamiento.jumpTo(0);
    } else {
      await desplazamiento.animateTo(
        0,
        duration: tiempo(context),
        curve: Curves.easeOut,
      );
    }
    if (mounted) focoBusqueda.requestFocus();
  }

  void mostrarTodas() {
    buscador.clear();
    setState(() => region = null);
  }

  @override
  void dispose() {
    buscador.dispose();
    focoBusqueda.dispose();
    desplazamiento.dispose();
    super.dispose();
  }

  Future<void> entrar() async {
    final seleccion = elegida;
    if (seleccion == null || abriendo) return;
    FocusScope.of(context).unfocus();
    setState(() => abriendo = true);
    final directorio = widget.directorio;
    final guardado = await directorio.recordar(seleccion);
    if (!mounted) return;
    soloSesion = !guardado;
    final repetido = directorio.ugeles.any(
      (u) => u.nombre == seleccion.nombre && u.id != seleccion.id,
    );
    final titulo = repetido
        ? '${seleccion.nombre} · ${seleccion.region}'
        : seleccion.nombre;
    await Navigator.push(
      context,
      rutaSuave(
        context,
        (_) => Menu(
          titulo,
          directorio.perfiles,
          widget.alCambiarTema,
          seleccion: seleccion,
        ),
      ),
    );
    if (!mounted) return;
    if (desplazamiento.hasClients) desplazamiento.jumpTo(0);
    setState(() => abriendo = false);
  }

  Widget cabecera(int cantidad) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Portada(
          'Elige tu UGEL',
          'Prepara clases y evaluaciones para tu comunidad educativa.',
        ),
        const SizedBox(height: 16),
        TextField(
          controller: buscador,
          focusNode: focoBusqueda,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: 'Buscar por UGEL o región',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: buscador.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpiar búsqueda',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(buscador.clear),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              Icons.tune_rounded,
              size: 19,
              color: tema.colorScheme.secondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: region ?? '',
                  borderRadius: BorderRadius.circular(20),
                  menuMaxHeight: 380,
                  style: tema.textTheme.labelLarge!.copyWith(
                    color: tema.colorScheme.secondary,
                  ),
                  items: [
                    for (final r in ['', ...widget.directorio.regiones])
                      DropdownMenuItem(
                        value: r,
                        child: Text(
                          r.isEmpty ? 'Todas las regiones' : r,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (r) {
                    FocusScope.of(context).unfocus();
                    setState(() => region = r == '' ? null : r);
                  },
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '$cantidad UGEL',
              style: tema.textTheme.bodySmall!.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final directorio = widget.directorio;
    final resultados = directorio.buscar(buscador.text, region);
    final disponible = resultados.contains(elegida);
    final mostrarRecientes = buscador.text.trim().isEmpty && region == null;
    final recientes = mostrarRecientes ? directorio.recientes : const <Ugel>[];
    final filas = [...recientes, ...resultados];

    return Scaffold(
      appBar: AppBar(
        leading: Icon(
          Icons.terrain_rounded,
          color: Theme.of(context).colorScheme.secondary,
        ),
        titleSpacing: 0,
        title: const Text('Amauta'),
        actions: [
          IconButton(
            tooltip: 'Ir al buscador',
            onPressed: irAlBuscador,
            icon: const Icon(Icons.search_rounded),
          ),
          CambiarTema(widget.alCambiarTema),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: desplazamiento,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: filas.isEmpty ? 2 : filas.length + 1,
                itemBuilder: (context, indice) {
                  if (indice == 0) return cabecera(resultados.length);
                  if (filas.isEmpty) {
                    return Aviso(
                      icono: Icons.search_off_rounded,
                      titulo: 'No encontramos esa UGEL.',
                      mensaje: 'Prueba con otro nombre, código o región.',
                      accion: 'Mostrar todas las UGEL',
                      alPulsar: mostrarTodas,
                    );
                  }
                  final i = indice - 1;
                  final ugel = filas[i];
                  final reciente = i < recientes.length;
                  final iniciaGrupo = reciente
                      ? i == 0
                      : i == recientes.length ||
                            filas[i - 1].region != ugel.region;
                  return EntradaSuave(
                    key: ValueKey((reciente, ugel.id)),
                    orden: mostrarRecientes && i < 5 ? i : 0,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (iniciaGrupo)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: 8,
                                bottom: 12,
                              ),
                              child: Semantics(
                                header: true,
                                child: Text(
                                  reciente
                                      ? 'Usadas recientemente'
                                      : ugel.region,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                            ),
                          if (iniciaGrupo && reciente && soloSesion)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: Text(
                                'Disponibles solo durante esta sesión.',
                              ),
                            ),
                          _OpcionUgel(
                            ugel: ugel,
                            seleccionada: elegida?.id == ugel.id,
                            alPulsar: () {
                              FocusScope.of(context).unfocus();
                              setState(() => elegida = ugel);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: AccionPrincipal(
                  'Continuar',
                  Icons.arrow_forward_rounded,
                  degradado: true,
                  alPulsar: disponible && !abriendo ? entrar : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpcionUgel extends StatelessWidget {
  const _OpcionUgel({
    required this.ugel,
    required this.seleccionada,
    required this.alPulsar,
  });
  final Ugel ugel;
  final bool seleccionada;
  final VoidCallback alPulsar;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Semantics(
      selected: seleccionada,
      child: AnimatedContainer(
        duration: tiempo(context),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: seleccionada ? c.secondaryContainer : c.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: seleccionada ? c.secondary : c.outlineVariant,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: c.surface,
              foregroundColor: c.secondary,
              child: const Icon(Icons.location_city_rounded),
            ),
            title: Text(ugel.nombre),
            subtitle: Text(
              ugel.provisional
                  ? '${ugel.dre}\nInscripción provisional'
                  : ugel.dre,
            ),
            trailing: AnimatedSwitcher(
              duration: tiempo(context),
              child: Icon(
                seleccionada
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                key: ValueKey(seleccionada),
                color: seleccionada ? c.secondary : c.outline,
              ),
            ),
            onTap: alPulsar,
          ),
        ),
      ),
    );
  }
}
