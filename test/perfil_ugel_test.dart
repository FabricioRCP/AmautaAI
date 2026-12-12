import 'dart:convert';

import 'package:amauta_ai/models/borrador_perfil.dart';
import 'package:amauta_ai/models/perfil_ugel.dart';
import 'package:amauta_ai/models/ugel.dart';
import 'package:amauta_ai/screens/espacio_ugel.dart';
import 'package:amauta_ai/services/almacenamiento.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const arequipa = Ugel(
  id: '040009',
  nombre: 'UGEL La Unión',
  dre: 'GRE Arequipa',
  region: 'Arequipa',
);
const piura = Ugel(
  id: '200003',
  nombre: 'UGEL La Unión',
  dre: 'DRE Piura',
  region: 'Piura',
);

void main() {
  test(
    'Los 12 apartados, respuestas negativas y ciclos se conservan',
    () async {
      final p = PerfilUgel()
        ..zona = 'Zona de cultivo'
        ..estudiantes = 'Trabajo en grupos'
        ..total = 17
        ..edadMinima = 8
        ..edadMaxima = 10
        ..tipo = 'Multigrado'
        ..lengua = 'Otra'
        ..otraLengua = 'Asháninka'
        ..bilingue = true
        ..internet = false
        ..electricidad = true
        ..impresora = false
        ..fuentes = 'Currículo regional\nPlan de trabajo'
        ..minutos = 45;
      p.porNivel['Primaria'] = 17;
      p.grados['Primaria'] = {'4.º', '3.º'};
      p.refuerzos.add('Expresión oral');
      p.logros['Comunicación'] = 'Proceso';
      expect(p.completos, 12);
      expect(p.porcentaje, 100);
      final copia = PerfilUgel.desdeJson(jsonDecode(jsonEncode(p.aJson())));
      expect(copia.aJson(), p.aJson());
      expect(copia.gradosElegidos, ['Primaria · Ciclo IV · 3.º, 4.º']);
      expect(copia.lenguaCompleta, 'Asháninka');
      expect(copia.internet, isFalse);
      final memoria = Almacenamiento();
      expect(await memoria.guardar(arequipa.id, p), isFalse);
      p.zona = 'Costa';
      await memoria.guardar(piura.id, p);
      expect(memoria.leer(arequipa.id).zona, 'Zona de cultivo');
      expect(memoria.leer(piura.id).zona, 'Costa');
      memoria.leer(piura.id).refuerzos.clear();
      expect(memoria.leer(piura.id).refuerzos, ['Expresión oral']);
    },
  );

  test('No se sustituye el último perfil con edades, minutos o cantidades inválidas', () async {
    final datos = Almacenamiento();
    final p = PerfilUgel()..total = 10;
    await datos.guardar(arequipa.id, p);
    p.porNivel['Inicial'] = 11;
    expect(p.errorCantidad, isNotNull);
    await expectLater(datos.guardar(arequipa.id, p), throwsArgumentError);
    expect(datos.leer(arequipa.id).porNivel, isEmpty);
    p.porNivel.addAll({'Inicial': 2, 'Primaria': 4, 'Secundaria': 3});
    expect(p.errorCantidad, isNotNull);
    p.porNivel['Secundaria'] = 4;
    expect(p.error, isNull);
    p
      ..edadMinima = 9
      ..edadMaxima = 7;
    expect(p.errorEdad, isNotNull);
    p
      ..edadMaxima = 9
      ..minutos = 0;
    expect(p.errorTiempo, isNotNull);
    p.minutos = 45;
    expect(p.error, isNull);
  });

  test('El borrador no inventa información y no repite datos ni etiquetas', () {
    final p = PerfilUgel();
    final vacio = BorradorPerfil.preparar(piura, p);
    expect(
      [vacio.zona, vacio.estudiantes, vacio.refuerzos],
      ['', '', <String>[]],
    );
    p
      ..zona = 'Valle'
      ..total = 15
      ..edadMinima = 8
      ..edadMaxima = 9;
    p.logros.addAll({
      'Matemática': 'Inicio',
      'Comunicación': 'Proceso',
      'Arte y Cultura': 'Logro esperado',
    });
    p.refuerzos.add('matemática');
    final b = BorradorPerfil.preparar(piura, p);
    expect(b.zona, 'UGEL La Unión · Piura\nValle');
    expect(b.estudiantes, contains('15 estudiantes'));
    expect(b.estudiantes, contains('8 a 9 años'));
    expect(b.refuerzos, ['matemática', 'Comunicación']);
    expect(p.zona, 'Valle');
    p
      ..zona = b.zona
      ..estudiantes = 'Texto corregido';
    final nuevo = BorradorPerfil.preparar(piura, p);
    expect(nuevo.estudiantes, 'Texto corregido');
    expect(nuevo.zona, b.zona);
  });

  Future<void> abrir(WidgetTester tester, Almacenamiento memoria) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData.dark(),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(ctx).push(
                MaterialPageRoute(
                  builder: (_) => EspacioUgel(arequipa, memoria),
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder campo(String nombre) => find.byKey(ValueKey(nombre));
  Future<void> escribir(
    WidgetTester tester,
    String nombre,
    String valor,
  ) async {
    await tester.ensureVisible(campo(nombre));
    await tester.pumpAndSettle();
    await tester.enterText(campo(nombre), valor);
    await tester.pump();
  }

  testWidgets(
    'Se pueden completar las seis tarjetas en 320 px y consultar el resumen',
    (tester) async {
      final memoria = Almacenamiento();
      await abrir(tester, memoria);
      Future<void> pulsa(String titulo) =>
          tocar(tester, find.text(titulo).first);
      Future<void> marca(String id) => tocar(tester, campo(id));
      await escribir(tester, 'zona', 'Valle');
      await escribir(tester, 'estudiantes', 'Trabajo en parejas');
      await pulsa('Matrícula y edades');
      await escribir(tester, 'total', '15');
      await escribir(tester, 'total-Primaria', '15');
      await escribir(tester, 'minima', '8');
      await escribir(tester, 'maxima', '9');
      await pulsa('Ciclos y grados');
      await marca('Primaria-3.º');
      await marca('Primaria-4.º');
      await pulsa('Multigrado');
      await pulsa('Lengua y recursos');
      await pulsa('Quechua');
      await marca('Educación intercultural bilingüe-true');
      await marca('Internet-false');
      await marca('Electricidad-true');
      await marca('Impresora o fotocopiadora-false');
      await pulsa('Refuerzos y logros');
      await pulsa('Fracciones');
      await pulsa('Registrar o cambiar logro');
      await tester.scrollUntilVisible(
        find.text('Matemática'),
        160,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await pulsa('Matemática');
      await pulsa('Proceso');
      await pulsa('Fuentes y tiempo');
      await escribir(tester, 'fuentes', 'Currículo regional');
      await escribir(tester, 'minutos', '45');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      final p = memoria.leer(arequipa.id);
      expect(p.porcentaje, 100);
      expect(p.logros, {'Matemática': 'Proceso'});
      expect(p.grados['Primaria'], {'3.º', '4.º'});
      expect(p.impresora, false);
      expect(find.text('Perfil completo al 100 %'), findsOneWidget);
      await pulsa('Ver resumen');
      expect(find.text('Resumen del perfil'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(Dialog), matching: find.text('Valle')),
        findsOneWidget,
      );
      await tocar(tester, find.byTooltip('Cerrar'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Cancelar el borrador conserva los datos y aplicarlo guarda los cambios revisados',
    (tester) async {
      final memoria = Almacenamiento();
      await memoria.guardar(
        arequipa.id,
        PerfilUgel()
          ..total = 18
          ..zona = 'Valle',
      );
      await abrir(tester, memoria);
      final preparar = find.text('Preparar borrador local');
      await tocar(tester, preparar);
      expect(find.text('El grupo tiene 18 estudiantes.'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField).first,
        'Cambio provisional',
      );
      await tocar(tester, find.text('Cancelar'));
      expect(memoria.leer(arequipa.id).zona, 'Valle');
      await tocar(tester, preparar);
      await tester.enterText(find.byType(TextField).first, 'Texto revisado');
      await tester.enterText(
        find.byType(TextField).last,
        'Fracciones\nfracciones\n Lectura ',
      );
      await tocar(tester, find.text('Aplicar borrador'));
      final p = memoria.leer(arequipa.id);
      expect(p.zona, 'Texto revisado');
      expect(p.refuerzos, ['Fracciones', 'Lectura']);
      expect(p.total, 18);
      expect(p.estudiantes, 'El grupo tiene 18 estudiantes.');
    },
  );

  testWidgets(
    'Salir guarda sin esperar el temporizador y permite corregir errores',
    (tester) async {
      final memoria = Almacenamiento();
      await abrir(tester, memoria);
      await tocar(tester, find.text('Matrícula y edades'));
      await escribir(tester, 'minima', '10');
      await escribir(tester, 'maxima', '6');
      expect(find.textContaining('La edad mínima'), findsOneWidget);
      await tocar(tester, find.byTooltip('Atrás'));
      await tocar(tester, find.text('Corregir'));
      await escribir(tester, 'maxima', '12');
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      expect(find.text('Abrir'), findsOneWidget);
      expect(memoria.leer(arequipa.id).edadMaxima, 12);
    },
  );
}
