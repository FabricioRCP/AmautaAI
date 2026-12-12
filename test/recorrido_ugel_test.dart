import 'package:amauta_ai/data/ugel.dart';
import 'package:amauta_ai/models/ugel.dart';
import 'package:amauta_ai/screens/examenes.dart';
import 'package:amauta_ai/screens/seleccion_ugel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> abrirEjemplo(
    WidgetTester tester, {
    bool reducirMovimiento = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(320, 640),
            disableAnimations: reducirMovimiento,
          ),
          child: const Scaffold(
            body: Examenes(ugel: 'UGEL Puno', contexto: ''),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final ejemplo = find.text('Ver examen de ejemplo');
    await tester.scrollUntilVisible(
      ejemplo,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(ejemplo);
    await tester.pump();
  }

  testWidgets('El ejemplo identifica la simulación y presenta los tres pasos', (
    tester,
  ) async {
    await abrirEjemplo(tester);
    expect(find.text('Datos de demostración'), findsOneWidget);
    expect(find.text('Creando preguntas…'), findsOneWidget);
    expect(find.text('En espera'), findsNWidgets(2));
    await tester.pump(const Duration(milliseconds: 1150));
    expect(find.textContaining('Verificando contenido'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Ajustando al contexto'), findsOneWidget);
    expect(find.text('Completado'), findsNWidgets(2));
    await tester.tap(find.text('Saltar al resultado'));
    await tester.pumpAndSettle();
    expect(find.text('La feria local'), findsOneWidget);
    expect(
      tester.getCenter(find.text('Copiar')).dy,
      tester.getCenter(find.text('Generar otro')).dy,
    );
  });

  testWidgets(
    'Al reducir el movimiento, el ejemplo abre directamente el resultado',
    (tester) async {
      await abrirEjemplo(tester, reducirMovimiento: true);
      expect(find.text('Saltar al resultado'), findsNothing);
      expect(find.text('La feria local'), findsOneWidget);
      await tester.pumpAndSettle();
    },
  );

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
      await tocar(find.text('Ver examen de ejemplo'));
      await tocar(find.text('Clave de respuestas'));
      expect(find.textContaining('En total son 24'), findsOneWidget);
      await tocar(find.byIcon(Icons.home_rounded));
      await tocar(find.text('Nuevo temario'));
      await tocar(find.text('Ver temario de ejemplo'));
      expect(find.text('El agua en la comunidad'), findsOneWidget);
      await tocar(find.byIcon(Icons.insights_rounded).last);
      await tocar(find.text('Milo Brisa'));
      expect(find.text('Promedio de 57 %'), findsOneWidget);
      await volver();
      await volver();
      await entrar('Cusco');
      expect(indicador, findsNothing);
      await tocar(espacio);
      expect(tester.widget<TextField>(zona).controller!.text, isEmpty);
      await volver();
      await volver();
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
