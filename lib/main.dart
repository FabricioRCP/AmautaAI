import 'package:material_ui/material_ui.dart';

import 'package:google_fonts/google_fonts.dart';

import 'data/ugel.dart';
import 'screens/seleccion_ugel.dart';
import 'screens/bienvenida.dart';
import 'widgets/marco_movil.dart';
import 'theme/tema.dart';
import 'widgets/aviso.dart';

import 'services/ia.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ia.detectar();
  GoogleFonts.config.allowRuntimeFetching = false;
  runApp(const Amauta());
}

class Amauta extends StatefulWidget {
  const Amauta({super.key});
  @override
  State<Amauta> createState() => _AmautaState();
}

class _AmautaState extends State<Amauta> {
  ThemeMode modo = ThemeMode.light;
  late final claro = crearTema(Brightness.light);
  late final oscuro = crearTema(Brightness.dark);
  late Future<DirectorioUgel> directorio = DirectorioUgel.cargar();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Amauta',
    debugShowCheckedModeBanner: false,
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: claro,
    darkTheme: oscuro,
    themeMode: modo,
    themeAnimationDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250),
    builder: (context, child) => MarcoMovil(child: child!),
    home: FutureBuilder<DirectorioUgel>(
      future: directorio,
      builder: (context, datos) => Bienvenida(
        inicio: datos.hasData
            ? SeleccionUgel(
                directorio: datos.requireData,
                alCambiarTema: (oscuro) => setState(
                  () => modo = oscuro ? ThemeMode.dark : ThemeMode.light,
                ),
              )
            : Scaffold(
                body: SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (datos.hasError)
                        Aviso(
                          icono: Icons.map_outlined,
                          titulo: 'No pudimos abrir el directorio',
                          mensaje: 'Vuelve a cargar la lista de UGEL.',
                          accion: 'Reintentar',
                          alPulsar: () => setState(
                            () => directorio = DirectorioUgel.cargar(),
                          ),
                        )
                      else ...[
                        const Text('Preparando el directorio de UGEL…'),
                        const SizedBox(height: 16),
                        const LinearProgressIndicator(),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    ),
  );
}
