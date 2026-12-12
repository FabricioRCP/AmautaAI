import 'package:material_ui/material_ui.dart';

import '../theme/tema.dart';
import 'paisaje.dart';

class Pagina extends StatelessWidget {
  const Pagina(this.titulo, this.contenido, {super.key, this.acciones});
  final String titulo;
  final List<Widget> contenido;
  final List<Widget>? acciones;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(titulo), actions: acciones),
    body: ContenidoPagina(contenido),
  );
}

class ContenidoPagina extends StatelessWidget {
  const ContenidoPagina(this.elementos, {super.key});
  final List<Widget> elementos;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        for (final elemento in elementos)
          Padding(padding: const EdgeInsets.only(bottom: 16), child: elemento),
      ],
    ),
  );
}

class CambiarTema extends StatelessWidget {
  const CambiarTema(this.alCambiar, {super.key});
  final ValueChanged<bool> alCambiar;
  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: oscuro ? 'Activar modo claro' : 'Activar modo oscuro',
      isSelected: oscuro,
      icon: const Icon(Icons.dark_mode_outlined),
      selectedIcon: const Icon(Icons.light_mode_rounded),
      onPressed: () => alCambiar(!oscuro),
    );
  }
}

class Portada extends StatelessWidget {
  const Portada(
    this.titulo,
    this.detalle, {
    super.key,
    this.icono,
    this.breve = false,
  });
  final String titulo, detalle;
  final Widget? icono;
  final bool breve;
  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final compacto =
        breve ||
        MediaQuery.sizeOf(context).width < 370 ||
        MediaQuery.sizeOf(context).height < 700;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bosque, pino],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(22, compacto ? 18 : 24, 22, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (icono != null) ...[icono!, const SizedBox(width: 12)],
                    Expanded(
                      child: Text(
                        titulo,
                        style:
                            (compacto || icono != null
                                    ? textos.headlineSmall
                                    : textos.headlineMedium)!
                                .copyWith(color: crema),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  detalle,
                  style: textos.bodyLarge!.copyWith(color: crema, height: 1.4),
                ),
              ],
            ),
          ),
          SizedBox(
            height: compacto ? 62 : 84,
            child: const CustomPaint(painter: Paisaje()),
          ),
        ],
      ),
    );
  }
}
