import '../models/aula.dart';
import '../widgets/logo_amauta.dart';

import 'package:material_ui/material_ui.dart';

import '../models/perfil_ugel.dart';
import '../models/ugel.dart';
import '../services/almacenamiento.dart';
import '../widgets/pagina.dart';
import '../widgets/transiciones.dart';

import 'inicio.dart';
import 'temarios.dart';
import 'seguimiento.dart';
import 'examenes.dart';
import 'espacio_ugel.dart';

class Menu extends StatefulWidget {
  const Menu(
    this.ugel,
    this.perfiles,
    this.alCambiarTema, {
    super.key,
    required this.seleccion,
  });
  final String ugel;
  final Ugel seleccion;
  final Almacenamiento perfiles;
  final ValueChanged<bool> alCambiarTema;
  @override
  State<Menu> createState() => _MenuState();
}

class _MenuState extends State<Menu> {
  int actual = 0;
  final historial = <int>[];
  late final aula = Aula(widget.seleccion.id, widget.ugel, widget.perfiles);

  @override
  void dispose() {
    aula.dispose();
    super.dispose();
  }

  void volver() {
    if (historial.isEmpty) {
      Navigator.pop(context);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => actual = historial.removeLast());
  }

  bool abrioSeguimiento = false;
  late PerfilUgel perfil = widget.perfiles.leer(widget.seleccion.id);

  Future<void> abrirEspacio() async {
    await Navigator.push(
      context,
      rutaSuave(context, (_) => EspacioUgel(widget.seleccion, widget.perfiles)),
    );
    if (mounted) {
      setState(() => perfil = widget.perfiles.leer(widget.seleccion.id));
    }
  }

  void seleccionar(int indice) {
    if (actual == indice) return;
    FocusScope.of(context).unfocus();
    setState(() {
      historial.add(actual);
      actual = indice;
      if (indice == 3) abrioSeguimiento = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final compacto =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(14) > 15;
    return PopScope(
      canPop: historial.isEmpty,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) volver();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: historial.isEmpty
              ? const Center(child: LogoAmauta(lado: 40))
              : BackButton(onPressed: volver),
          titleSpacing: 0,
          title: AnimatedSwitcher(
            duration: tiempo(context),
            child: Text(
              ['Amauta', 'Exámenes', 'Asesoría', 'Seguimiento'][actual],
              key: ValueKey(actual),
            ),
          ),
          actions: [
            if (actual == 0)
              IconButton(
                tooltip: 'Cambiar UGEL',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.swap_horiz_rounded),
              ),
            IconButton(
              tooltip: 'Espacio de la UGEL',
              icon: const Hero(
                tag: 'espacio-ugel',
                child: Icon(Icons.location_city_rounded),
              ),
              onPressed: abrirEspacio,
            ),
            CambiarTema(widget.alCambiarTema),
          ],
        ),
        body: EntradaSuave(
          paso: actual,
          child: ListenableBuilder(
            listenable: aula,
            builder: (_, _) => IndexedStack(
              index: actual,
              children: [
                Inicio(
                  aula: aula,
                  nuevoExamen: () => nuevoMaterial(context, aula, perfil),
                  ugel: widget.ugel,
                  perfil: perfil,
                  abrirModulo: seleccionar,
                  abrirEspacio: abrirEspacio,
                ),
                TickerMode(enabled: actual == 1, child: Examenes(aula, perfil)),
                TickerMode(enabled: actual == 2, child: Temarios(aula, perfil)),
                if (abrioSeguimiento)
                  Seguimiento(aula, perfil)
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          height: compacto ? 62 : 76,
          selectedIndex: actual,
          onDestinationSelected: seleccionar,
          animationDuration: Duration(
            milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 250,
          ),
          labelBehavior: compacto
              ? NavigationDestinationLabelBehavior.alwaysHide
              : NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_rounded),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.fact_check_rounded),
              label: 'Exámenes',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_rounded),
              label: 'Asesoría',
            ),
            NavigationDestination(
              icon: Icon(Icons.insights_rounded),
              label: 'Seguimiento',
            ),
          ],
        ),
      ),
    );
  }
}
