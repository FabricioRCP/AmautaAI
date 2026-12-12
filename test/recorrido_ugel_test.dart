import 'package:amauta_ai/data/ugel.dart';
import 'package:amauta_ai/models/ugel.dart';

import 'package:amauta_ai/screens/seleccion_ugel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'El contexto guardado pertenece a su UGEL y los accesos abren el módulo correcto',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Future<void> tocar(Finder control) async {
        if (control.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            control,
            180,
            scrollable: find
                .descendant(
                  of: find.byType(ListView).first,
                  matching: find.byType(Scrollable),
                )
                .first,
          );
        }
        await tester.ensureVisible(control);
        await tester.pumpAndSettle();
        await tester.tap(control);
        await tester.pumpAndSettle();
      }

      Future<void> entrar(String region) async {
        await tester.enterText(find.byType(TextField), region);
        await tester.pumpAndSettle();
        await tocar(find.text('UGEL $region'));
        await tocar(find.text('Continuar'));
        expect(find.text('Buenos días, docente'), findsOneWidget);
      }

      Future<void> volver() async {
        await tester.tap(find.byTooltip('Atrás'));
        await tester.pumpAndSettle();
      }

      final espacio = find.byTooltip('Espacio de la UGEL');
      final indicador = find.text('Personalizado con datos de tu UGEL');
      const catalogo = [
        Ugel(
          id: '080001',
          nombre: 'UGEL Cusco',
          dre: 'DRE Cusco',
          region: 'Cusco',
        ),
        Ugel(
          id: '210001',
          nombre: 'UGEL Puno',
          dre: 'DRE Puno',
          region: 'Puno',
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('es'),
          supportedLocales: const [Locale('es')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: SeleccionUgel(
            alCambiarTema: (_) {},
            directorio: DirectorioUgel(catalogo),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'abcdef');
      await tester.pumpAndSettle();
      expect(find.text('No encontramos esa UGEL.'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await entrar('Puno');
      await tocar(espacio);
      final zona = find.byKey(const ValueKey('zona'));
      final guardar = find.byKey(const ValueKey('guardarPerfil'));
      await tester.enterText(zona, 'Quinua');
      await tester.pump();
      expect(find.text('6 caracteres'), findsOneWidget);
      await tocar(guardar);
      expect(find.text('Guardado en sesión'), findsOneWidget);
      await volver();
      expect(indicador, findsOneWidget);
      await tocar(find.text('Nuevo examen'));
      expect(find.text('Crear material'), findsOneWidget);
      await volver();
      await tocar(find.byIcon(Icons.fact_check_rounded).last);
      expect(find.text('Mis exámenes'), findsOneWidget);
      await tocar(find.byIcon(Icons.menu_book_rounded).last);
      expect(find.text('Nueva asesoría'), findsOneWidget);
      await tocar(find.byIcon(Icons.insights_rounded).last);
      await tocar(find.text('Cargar tres ejemplos ficticios'));
      await tocar(find.text('Milo Brisa'));
      expect(find.text('En riesgo'), findsOneWidget);
      await volver();
      await volver();
      expect(find.text('Nueva asesoría'), findsOneWidget);
      await volver();
      expect(find.text('Mis exámenes'), findsOneWidget);
      await volver();
      await tocar(find.byTooltip('Cambiar UGEL'));
      await entrar('Cusco');
      expect(indicador, findsNothing);
      await tocar(espacio);
      expect(tester.widget<TextField>(zona).controller!.text, isEmpty);
      await volver();
      await tocar(find.byTooltip('Cambiar UGEL'));
      await entrar('Puno');
      await tocar(espacio);
      expect(tester.widget<TextField>(zona).controller!.text, 'Quinua');
      await tester.enterText(zona, '   ');
      await tocar(guardar);
      await volver();
      expect(indicador, findsNothing);
    },
  );
}
