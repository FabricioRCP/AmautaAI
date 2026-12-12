import 'package:amauta_ai/data/areas_curriculares.dart';
import 'package:amauta_ai/data/grados.dart';
import 'package:amauta_ai/data/ugel.dart';
import 'package:amauta_ai/screens/bienvenida.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Padrón de ESCALE de septiembre de 2026 y búsquedas por código y región',
    () async {
      final ugeles = await cargarUgeles();
      final directorio = DirectorioUgel(ugeles);
      expect(ugeles.length, 229);
      expect(ugeles.map((u) => u.id).toSet(), hasLength(229));
      expect(ugeles.map((u) => u.dre).toSet(), hasLength(26));
      expect(directorio.regiones, hasLength(25));
      expect(ugeles.where((u) => u.provisional), hasLength(4));
      expect(directorio.buscar('brena', null).single.id, '150104');
      expect(
        directorio.buscar('010001', null).single.nombre,
        'UGEL Chachapoyas',
      );
      expect(directorio.buscar('03 lima', null).single.nombre, 'UGEL 03 Breña');
      final uniones = directorio.buscar('la union', null);
      expect(uniones, hasLength(2));
      expect(directorio.buscar('la unión', 'Piura').single.id, '200003');
      for (final ugel in [...uniones, uniones.first]) {
        await directorio.recordar(ugel);
      }
      expect(directorio.recientes.map((u) => u.region), ['Arequipa', 'Piura']);
    },
    // El servidor de pruebas web de Flutter no distribuye los recursos de la app.
    testOn: 'vm',
  );

  test('Inicial distingue las edades del ciclo II y de las evaluaciones', () {
    expect(gradosPorNivel['Inicial'], ['3 años', '4 años', '5 años']);
    expect(gradosParaExamen['Inicial'], ['4 años', '5 años']);
    List<String> areas(List<String> grados) =>
        areasParaGrados('Inicial', grados, castellanoComoSegundaLengua: true);
    expect(areas(['4 años']), isNot(contains(castellanoSegundaLengua)));
    expect(areas(['5 años']), contains(castellanoSegundaLengua));
    expect(
      areas(['4 años', '5 años']),
      isNot(contains(castellanoSegundaLengua)),
    );
  });

  for (final reducido in [true, false]) {
    testWidgets(
      'La bienvenida respeta el tiempo mínimo con movimiento reducido = $reducido',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reducido),
              child: const Bienvenida(inicio: Text('Directorio')),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 4));
        expect(find.text('Amauta'), findsOneWidget);
        expect(find.text('Directorio'), findsNothing);
        await tester.pump(duracionBienvenida - const Duration(seconds: 4));
        // Flutter notifica el final en el primer fotograma posterior al límite.
        await tester.pump(const Duration(milliseconds: 16));
        expect(find.text('Directorio'), findsOneWidget);
        expect(find.text('Amauta'), findsNothing);
      },
    );
  }
}
