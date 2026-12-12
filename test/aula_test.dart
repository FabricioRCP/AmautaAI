import 'package:amauta_ai/models/aula.dart';
import 'package:amauta_ai/models/perfil_ugel.dart';
import 'package:amauta_ai/data/alumnos.dart';
import 'package:amauta_ai/data/reactivos.dart';
import 'package:amauta_ai/data/temas_examen.dart';
import 'package:amauta_ai/services/examen_pdf.dart';
import 'package:amauta_ai/services/almacenamiento.dart';
import 'package:amauta_ai/services/recomendacion_local.dart';
import 'package:amauta_ai/services/asesor_local.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Los pesos son exactos y la falta de evidencia no se considera C', () {
    final a = <String, dynamic>{'nivel': 'Primaria', 'grado': '4.º'};
    expect(estadoAlumno(a), 'Sin evaluar');
    expect(promedioAlumno(a), 'Sin notas');
    a['notas'] = [
      {'curso': 'Matemática', 'peso': 4000, 'nota': 'C'},
    ];
    expect(estadoAlumno(a), 'En riesgo');
    a['notas'].add({'curso': 'Matemática', 'peso': 6000, 'nota': 'AD'});
    expect(pesoTotal(notas(a)), 10000);
    expect(valorCurso(a, 'Matemática'), closeTo(2.8, .0001));
    expect(promedioAlumno(a), 'A');
    expect(estadoAlumno(a), 'Sin alerta');
    expect(cursosAlumno(a), contains('Personal Social'));
    expect(cursosAlumno(a), isNot(contains('Ciencias Sociales')));
  });
  test('Familia, cursos, notas y asesorías se aíslan por UGEL', () async {
    final db = Almacenamiento();
    final a = Aula('040009', 'La Unión', db),
        b = Aula('200003', 'La Unión', db);
    await a.registrar('alumnos', {
      ...ejemplosClase().first,
      'familia': [
        {'nombre': 'Familiar de ejemplo'},
      ],
    });
    await a.registrar('asesorias', {
      'id': 'asesoria',
      'tema': 'Cuidado del agua',
    });
    expect(b.lista('alumnos'), isEmpty);
    expect(b.lista('asesorias'), isEmpty);
    expect(
      familia(a.lista('alumnos').first).single['nombre'],
      'Familiar de ejemplo',
    );
    await a.quitar('alumnos', 'demo-0');
    expect(a.lista('alumnos'), isEmpty);
  });
  test('El modelo aprende solo ajustes del curso y grado correspondientes', () {
    final p = PerfilUgel()..minutos = 25;
    final planes = recomendarPorGrado(
      nivel: 'Primaria',
      grados: ['3.º', '4.º'],
      curso: 'Matemática',
      tema: temaFeria,
      perfil: p,
      ajustes: {'3.º': (minutos: 25, preguntas: 11, dificultad: 'Avanzada')},
    );
    final ejemplo = ejemploDocente(planes.first, p, true);
    final normales = recomendarConModelo(planes, p, []);
    final siguiente = recomendarConModelo(planes, p, [ejemplo]);
    expect(
      siguiente.first.sugerencia.preguntas,
      greaterThan(normales.first.sugerencia.preguntas),
    );
    expect(siguiente.first.sugerencia.dificultad, 'Avanzada');
    expect(siguiente.last.sugerencia, normales.last.sugerencia);
    expect(ejemplo.keys, isNot(contains('estudiantes')));
  });
  test('Los enunciados propios aparecen solo en el grado indicado', () {
    final planes = recomendarPorGrado(
      nivel: 'Primaria',
      grados: ['3.º', '4.º'],
      curso: 'Comunicación',
      tema: 'Lectura',
      perfil: PerfilUgel(),
    );
    const extras = <Registro>[
      {
        'grado': '4.º',
        'texto': 'Pregunta del aula',
        'criterio': 'Criterio propio',
      },
    ];
    expect(
      preguntasPara(planes.first, extras).first.texto,
      isNot('Pregunta del aula'),
    );
    expect(
      preguntasPara(planes.last, extras).first.solucion,
      'Criterio propio',
    );
  });
  test(
    'PDF reales por grado, una clave por lote y eliminación independiente',
    () async {
      final db = Almacenamiento();
      final aula = Aula('040009', 'UGEL La Unión', db);
      for (final tipo in tiposMaterial) {
        final planes = recomendarPorGrado(
          nivel: 'Primaria',
          grados: ['3.º', '4.º'],
          curso: 'Matemática',
          tema: temaFeria,
          perfil: PerfilUgel(),
        );
        final docs = await producirMaterial(
          aula,
          planes,
          tipo: tipo,
          docente: '',
          institucion: '',
          seccion: 'A',
          capacidad: '',
          propias: [],
        );
        expect(docs.map((d) => d.tipo), [tipo, tipo, 'Clave']);
        expect(docs.map((d) => d.datos['cantidad']), [8, 10, 18]);
        for (final d in docs) {
          expect(String.fromCharCodes(d.bytes.take(5)), '%PDF-');
        }
        await aula.guardarPdf(docs);
        final recargada = Aula(aula.codigo, aula.ugel, db);
        expect(recargada.documentos.first.bytes, docs.last.bytes);
        await recargada.quitarPdf(docs[0]);
        expect(recargada.documentos.any((d) => d.id == docs[0].id), isFalse);
      }
      expect(aula.cantidadPdf, 6);
      expect(Aula('200003', 'UGEL La Unión', db).cantidadPdf, 0);
    },
    testOn: 'vm',
  );
}
