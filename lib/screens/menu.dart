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
      actual = indice;
      if (indice == 3) abrioSeguimiento = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final compacto =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(14) > 15;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: AnimatedSwitcher(
          duration: tiempo(context),
          child: Text(
            ['Amauta', 'Exámenes', 'Temarios', 'Seguimiento'][actual],
            key: ValueKey(actual),
          ),
        ),
        actions: [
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
        child: IndexedStack(
          index: actual,
          children: [
            Inicio(
              ugel: widget.ugel,
              perfil: perfil,
              abrirModulo: seleccionar,
              abrirEspacio: abrirEspacio,
            ),
            TickerMode(
              enabled: actual == 1,
              child: Examenes(
                ugel: widget.ugel,
                contexto: perfil.zona,
                perfil: perfil,
              ),
            ),
            TickerMode(
              enabled: actual == 2,
              child: Temarios(
                ugel: widget.ugel,
                contexto: perfil.zona,
                perfil: perfil,
              ),
            ),
            if (abrioSeguimiento)
              Seguimiento(widget.ugel)
            else
              const SizedBox.shrink(),
          ],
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
            label: 'Temarios',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_rounded),
            label: 'Seguimiento',
          ),
        ],
      ),
    );
  }
}
