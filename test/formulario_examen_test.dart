import 'package:amauta_ai/data/areas_curriculares.dart';
import 'package:amauta_ai/data/grados.dart';
import 'package:amauta_ai/data/practica_feria.dart';
import 'package:amauta_ai/data/temas_examen.dart';
import 'package:amauta_ai/models/perfil_ugel.dart';
import 'package:amauta_ai/models/plan_examen.dart';
import 'package:amauta_ai/screens/formulario_examen.dart';
import 'package:amauta_ai/screens/resultado_examen.dart';
import 'package:amauta_ai/services/recomendacion_local.dart';
import 'package:amauta_ai/widgets/accion_principal.dart';
import 'package:amauta_ai/widgets/ajustes_grado.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  List<PlanGrado> primaria(
    PerfilUgel perfil, {
    String tema = temaFeria,
    List<String> grados = const ['4.º', '3.º'],
  }) => recomendarPorGrado(
    nivel: 'Primaria',
    grados: grados,
    curso: 'Matemática',
    tema: tema,
    perfil: perfil,
  );

  test('Todos los cursos ofrecen temas, grados y ciclos válidos', () {
    for (final nivel in gradosParaExamen.keys) {
      for (final grado in gradosParaExamen[nivel]!) {
        for (final segunda in [true, false]) {
          for (final curso in areasParaGrados(nivel, [
            grado,
          ], castellanoComoSegundaLengua: segunda)) {
            final ideas = ideasDeTema(nivel, [grado], curso);
            expect(ideas.toSet(), hasLength(3));
            final plan = recomendarPorGrado(
              nivel: nivel,
              grados: [grado],
              curso: curso,
              tema: ideas.first,
              perfil: PerfilUgel(),
            ).single;
            expect(ciclosPorNivel[nivel]![plan.ciclo], contains(grado));
            expect(plan.valores.minutos, greaterThan(0));
            expect(plan.valores.preguntas, greaterThan(0));
            if (nivel == 'Inicial') expect(plan.valores.dificultad, 'Básica');
          }
        }
      }
    }
  });

  test(
    'Comprensión lectora y actividades prácticas reservan tiempo para la tarea',
    () {
      PlanGrado para(String curso, String tema) => recomendarPorGrado(
        perfil: PerfilUgel(),
        nivel: 'Primaria',
        grados: ['4.º'],
        curso: curso,
        tema: tema,
      ).single;
      final lectura = para('Comunicación', 'Comprensión lectora');
      final dialogo = para('Comunicación', 'Diálogo');
      expect(lectura.valores.preguntas, lessThan(dialogo.valores.preguntas));
      expect(lectura.motivo, contains('leer el texto'));
      final arte = para('Arte y Cultura', 'Patrones en los tejidos');
      expect(arte.motivo, contains('observar'));
      expect(arte.valores.minutos, dialogo.valores.minutos);
    },
  );

  test(
    'Orden escolar, explicación y ajustes por perfil sin inventar datos',
    () {
      final perfil = PerfilUgel();
      final base = primaria(perfil);
      expect(base.map((p) => p.grado), ['3.º', '4.º']);
      expect(base.map((p) => p.valores.preguntas), [8, 10]);
      expect(base.map((p) => p.valores.minutos), [30, 35]);
      expect(primaria(perfil, grados: []), isEmpty);
      expect(primaria(perfil, tema: ' '), isEmpty);
      perfil.tipo = 'Unidocente';
      expect(primaria(perfil).first.valores.preguntas, 7);
      perfil.logros['Matemática'] = 'Logro esperado';
      expect(primaria(perfil).last.valores.dificultad, 'Avanzada');
      perfil.refuerzos.add('multiplicacion');
      perfil.minutos = 15;
      for (final plan in primaria(perfil)) {
        expect(plan.valores.minutos, 15);
        expect(plan.valores.dificultad, 'Básica');
        expect(plan.motivo, contains('reforzar'));
        expect(plan.motivo, contains('alternar'));
        expect(plan.motivo, contains('15 min'));
      }
      expect(
        primaria(perfil, tema: 'Fracciones').last.valores.dificultad,
        'Avanzada',
      );
      perfil.minutos = 1;
      expect(primaria(perfil).last.valores.preguntas, 1);
      perfil.edadMaxima = 7;
      expect(
        primaria(perfil, tema: 'Fracciones').first.motivo,
        contains('voz alta'),
      );
      expect(primaria(perfil, grados: ['1.º', '1.º', '4 años']).length, 1);
    },
  );

  test('Las prácticas locales tienen alternativas únicas y clave comprobable en los cuatro grados', () {
    for (final dificultad in dificultades) {
      for (final grado in ['3.º', '4.º', '5.º', '6.º']) {
        final plan = recomendarPorGrado(
          nivel: 'Primaria',
          grados: [grado],
          curso: 'Matemática',
          tema: temaFeria,
          perfil: PerfilUgel(),
          ajustes: {
            grado: (dificultad: dificultad, preguntas: 30, minutos: 55),
          },
        ).single;
        final examen = practicaFeria(plan);
        expect(examen.grado, plan.grupo);
        expect(examen.preguntas.map((p) => p.enunciado).toSet(), hasLength(30));
        for (final (index, p) in examen.preguntas.indexed) {
          expect(p.numero, index + 1);
          expect(p.alternativas.values.toSet(), hasLength(4));
          final valores = RegExp(r'\d+')
              .allMatches(p.enunciado)
              .map((m) => int.parse(m[0]!))
              .toList();
          final correcto =
              valores[0] * valores[1] - (valores.length == 3 ? valores[2] : 0);
          expect(p.alternativas[p.correcta], correcto.toString());
          expect(p.justificacion, contains(correcto.toString()));
        }
      }
    }
    expect(
      admitePractica(primaria(PerfilUgel(), tema: 'Geometría').first),
      isFalse,
    );
    expect(
      admitePractica(primaria(PerfilUgel(), grados: ['1.º']).first),
      isFalse,
    );
  });

  Finder id(String nombre) => find.byKey(ValueKey(nombre));
  Future<void> abrir(
    WidgetTester tester,
    PerfilUgel perfil, {
    double escala = 1,
  }) async {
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
        home: Scaffold(
          body: FormularioExamen(
            ugel: 'UGEL La Unión',
            perfil: perfil,
            ejemplo: (_) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> ver(WidgetTester tester, Finder f) async {
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        f,
        150,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder f) async {
    await ver(tester, f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  PlanGrado leer(WidgetTester tester, String grupo) =>
      tester.widget<TarjetaGrado>(id('plan-$grupo')).plan;

  testWidgets(
    'Dos grados, edición independiente, dos prácticas y restauración sin perder la selección',
    (tester) async {
      await abrir(tester, PerfilUgel());
      await tocar(tester, id('grado-3.º'));
      expect(find.text('Multigrado · 2 planes independientes'), findsOneWidget);
      await ver(tester, find.textContaining('Usamos valores de referencia'));
      await tocar(tester, find.byTooltip('Editar 3.º de primaria'));
      await tocar(tester, find.text('Avanzada'));
      await tester.enterText(id('Preguntas'), '0');
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Aplicar ajustes'));
      expect(find.text('Escribe al menos 1.'), findsOneWidget);
      await tester.enterText(id('Preguntas'), '6');
      await tester.enterText(id('Duración en minutos'), '25');
      await tocar(tester, find.text('Aplicar ajustes'));
      await ver(tester, id('plan-3.º de primaria'));
      expect(leer(tester, '3.º de primaria').valores, (
        dificultad: 'Avanzada',
        preguntas: 6,
        minutos: 25,
      ));
      await ver(tester, id('plan-4.º de primaria'));
      expect(leer(tester, '4.º de primaria').valores.preguntas, 10);
      await tocar(tester, find.text('Preparar 2 prácticas'));
      await tocar(tester, find.text('Abrir práctica de 3.º'));
      final a = tester
          .widget<ResultadoExamen>(find.byType(ResultadoExamen))
          .examen;
      expect(a.preguntas, hasLength(6));
      await tocar(tester, find.text('Ver planes'));
      await tocar(tester, find.text('Abrir práctica de 4.º'));
      final b = tester
          .widget<ResultadoExamen>(find.byType(ResultadoExamen))
          .examen;
      expect(b.preguntas, hasLength(10));
      expect(a.preguntas.first.enunciado, isNot(b.preguntas.first.enunciado));
      await tocar(tester, find.text('Ver planes'));
      await tocar(tester, find.text('Volver a editar'));
      await tester.drag(find.byType(ListView).first, const Offset(0, 380));
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Usar recomendación'));
      expect(leer(tester, '3.º de primaria').valores.preguntas, 8);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Perfil precargado, tema libre y curso por nivel, con letras grandes',
    (tester) async {
      final p = PerfilUgel()
        ..tipo = 'Multigrado'
        ..lengua = 'Aimara';
      p.grados['Inicial'] = {'3 años', '5 años'};
      await abrir(tester, p, escala: 1.25);
      expect(find.text('3 años'), findsNothing);
      expect(tester.widget<FilterChip>(id('grado-5 años')).selected, isTrue);
      await tocar(tester, id('curso'));
      await tocar(tester, id('curso-$castellanoSegundaLengua'));
      expect(find.text(castellanoSegundaLengua), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, 1100));
      await tester.pumpAndSettle();
      await tocar(tester, id('grado-4 años'));
      expect(find.text(castellanoSegundaLengua), findsNothing);
      await tocar(tester, id('curso'));
      expect(id('curso-$castellanoSegundaLengua'), findsNothing);
      await tocar(tester, id('curso-Psicomotriz'));
      await tester.drag(find.byType(ListView).first, const Offset(0, 1100));
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Secundaria'));
      expect(id('grado-4 años'), findsNothing);
      await tocar(tester, id('curso'));
      expect(id('curso-Psicomotriz'), findsNothing);
      const area = 'Desarrollo Personal, Ciudadanía y Cívica';
      await tocar(tester, id('curso-$area'));
      await ver(tester, id('tema'));
      await tester.enterText(id('tema'), 'Convivencia y diálogo');
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Revisar plan'));
      expect(find.text('Convivencia y diálogo'), findsOneWidget);
      expect(find.textContaining('Desarrollo Personal'), findsOneWidget);
      expect(find.text('Plan de evaluación'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Sin grado o sin tema se deshabilita la acción y no queda un plan anterior',
    (tester) async {
      await abrir(tester, PerfilUgel());
      await tocar(tester, id('grado-4.º'));
      expect(find.text('Elige al menos un grado.'), findsOneWidget);
      await ver(tester, id('revisarPlanes'));
      expect(
        tester.widget<AccionPrincipal>(id('revisarPlanes')).alPulsar,
        isNull,
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, 1000));
      await tester.pumpAndSettle();
      await tocar(tester, id('grado-2.º'));
      await ver(tester, id('tema'));
      await tester.enterText(id('tema'), '  ');
      await tester.pumpAndSettle();
      expect(find.text('Escribe o elige un tema.'), findsOneWidget);
      await ver(tester, id('revisarPlanes'));
      expect(
        tester.widget<AccionPrincipal>(id('revisarPlanes')).alPulsar,
        isNull,
      );
      expect(find.byType(TarjetaGrado), findsNothing);
    },
  );
}
