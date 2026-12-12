import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/alumnos.dart';
import '../data/grados.dart';
import '../models/aula.dart';
import '../models/perfil_ugel.dart';
import '../widgets/controles.dart';
import '../widgets/selector_opciones.dart';

Future<Registro?> _formulario(
  BuildContext context,
  String titulo,
  Registro datos,
  List<Widget> Function(StateSetter) campos,
) {
  final form = GlobalKey<FormState>();
  return showDialog<Registro>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, actualizar) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        scrollable: true,
        title: Text(titulo),
        content: Form(
          key: form,
          child: SizedBox(
            width: 370,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: campos(actualizar),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, datos);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );
}

Widget _texto(
  Registro d,
  String clave,
  String etiqueta, {
  bool obligatorio = false,
  String? Function(String)? validar,
  bool ocultar = false,
  TextInputType? teclado,
  String? ayuda,
}) => TextFormField(
  key: ValueKey(clave),
  initialValue: d[clave] ?? '',
  obscureText: ocultar,
  keyboardType: teclado,
  decoration: InputDecoration(
    labelText: etiqueta,
    helperText: ayuda,
    helperMaxLines: 3,
    errorMaxLines: 3,
  ),
  onChanged: (v) => d[clave] = v.trim(),
  validator: (v) {
    final s = v?.trim() ?? '';
    if (obligatorio && s.isEmpty) return 'Completa este campo.';
    if (s.isNotEmpty) return validar?.call(s);
    return null;
  },
);

Future<Registro?> fichaAlumno(
  BuildContext context,
  PerfilUgel perfil, [
  Registro? original,
]) {
  final nivel =
      perfil.grados.keys
          .where((n) => perfil.grados[n]!.isNotEmpty)
          .firstOrNull ??
      'Primaria';
  final d = <String, dynamic>{
    'id': identificador(),
    'nivel': nivel,
    'grado': perfil.grados[nivel]?.firstOrNull ?? gradosPorNivel[nivel]!.first,
    'segunda':
        perfil.bilingue == true ||
        perfil.lengua.isNotEmpty && perfil.lengua != 'Castellano',
    ...?original,
  };
  return _formulario(
    context,
    original == null ? 'Nuevo alumno' : 'Editar alumno',
    d,
    (actualizar) => [
      _texto(d, 'nombre', 'Apellidos y nombres', obligatorio: true),
      listaOpciones(
        'Nivel',
        gradosPorNivel.keys.toList(),
        d['nivel'],
        (n) => actualizar(() {
          d['nivel'] = n;
          d['grado'] = gradosPorNivel[n]!.first;
        }),
      ),
      listaOpciones(
        'Grado o edad',
        gradosPorNivel[d['nivel']]!,
        d['grado'],
        (g) => actualizar(() => d['grado'] = g),
      ),
      _texto(d, 'seccion', 'Sección'),
      _texto(
        d,
        'edad',
        'Edad',
        teclado: TextInputType.number,
        validar: (v) =>
            (int.tryParse(v) ?? 0) > 0 && (int.tryParse(v) ?? 100) < 100
            ? null
            : 'Revisa la edad.',
      ),
      _texto(d, 'codigo', 'Código del estudiante'),
      _texto(d, 'observacion', 'Observaciones'),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Castellano como segunda lengua'),
        value: d['segunda'],
        onChanged: (v) => actualizar(() => d['segunda'] = v == true),
      ),
      if (original != null && notas(original).isNotEmpty)
        const Text(
          'Al cambiar de grado, se conservan los cursos que ya tienen notas.',
        ),
    ],
  );
}

Future<Registro?> fichaFamiliar(BuildContext context, [Registro? original]) {
  final d = <String, dynamic>{'id': identificador(), ...?original};
  return _formulario(
    context,
    'Ficha familiar',
    d,
    (_) => [
      const Text(
        'Para la demostración usa datos ficticios. Esta versión guarda los datos en el dispositivo sin cifrarlos. El DNI es opcional.',
      ),
      _texto(d, 'nombre', 'Nombre del familiar', obligatorio: true),
      _texto(d, 'parentesco', 'Parentesco o vínculo', obligatorio: true),
      _texto(
        d,
        'telefono',
        'Teléfono',
        obligatorio: true,
        teclado: TextInputType.phone,
        validar: (v) =>
            RegExp(r'^[+]?[0-9]{6,15}$')
                .hasMatch(v.replaceAll(RegExp(r'[ ()-]'), ''))
            ? null
            : 'Revisa el número de teléfono.',
      ),
      _texto(
        d,
        'dni',
        'DNI opcional',
        ocultar: true,
        teclado: TextInputType.number,
        validar: (v) => RegExp(r'^[0-9]{8}$').hasMatch(v)
            ? null
            : 'El DNI tiene ocho dígitos.',
      ),
    ],
  );
}

Future<Registro?> fichaActividad(
  BuildContext context,
  Registro alumno,
  String curso, [
  Registro? original,
]) {
  final lista = notas(alumno, curso)
    ..removeWhere((n) => n['id'] == original?['id']);
  final libre = 10000 - pesoTotal(lista);
  final d = <String, dynamic>{
    'id': identificador(),
    'curso': curso,
    'tipo': tiposActividad.first,
    'nota': '',
    ...?original,
  };
  final hoy = DateTime.now();
  d['fecha'] ??= '${hoy.day}/${hoy.month}/${hoy.year}';
  return _formulario(
    context,
    original == null ? 'Nueva nota' : 'Editar nota',
    d,
    (actualizar) => [
      Text(curso),
      listaOpciones(
        'Actividad',
        tiposActividad,
        d['tipo'],
        (v) => actualizar(() => d['tipo'] = v),
      ),
      _texto(d, 'titulo', 'Nombre de la actividad', obligatorio: true),
      _texto(
        d,
        'fecha',
        'Fecha',
        obligatorio: true,
        validar: (v) {
          final partes = v.split('/').map(int.tryParse).toList();
          if (partes.length != 3 || partes.contains(null)) {
            return 'Usa día/mes/año.';
          }
          final fecha = DateTime.tryParse(
            '${partes[2]!.toString().padLeft(4, "0")}-${partes[1]!.toString().padLeft(2, "0")}-${partes[0]!.toString().padLeft(2, "0")}',
          );
          return fecha == null ||
                  fecha.day != partes[0] ||
                  fecha.month != partes[1] ||
                  partes[2]! < 1900
              ? 'Revisa la fecha.'
              : null;
        },
      ),
      FormField<String>(
        initialValue: d['nota'],
        validator: (_) => escala.contains(d['nota']) ? null : 'Elige la nota.',
        builder: (campo) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectorOpciones('Nota', escala, d['nota'], (v) {
              campo.didChange(v);
              actualizar(() => d['nota'] = v);
            }),
            if (campo.hasError)
              Text(
                campo.errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      TextFormField(
        key: const ValueKey('peso'),
        initialValue: original == null
            ? ''
            : (original['peso'] / 100).toString(),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))],
        decoration: InputDecoration(
          labelText: 'Peso en el curso',
          suffixText: '%',
          helperText: 'Disponible · ${porcentaje(libre)}',
          errorMaxLines: 3,
        ),
        validator: (v) {
          final s = (v ?? '').replaceAll(',', '.');
          if (!RegExp(r'^[0-9]{1,3}([.][0-9]{1,2})?$').hasMatch(s)) {
            return 'Ingresa un porcentaje válido.';
          }
          final peso = (double.parse(s) * 100).round();
          if (peso <= 0 || peso > libre) {
            return 'Elige un peso positivo de hasta ${porcentaje(libre)}.';
          }
          d['peso'] = peso;
          return null;
        },
      ),
      _texto(d, 'comentario', 'Comentario o evidencia'),
    ],
  );
}

Future<String?> nuevoCurso(BuildContext context, Registro alumno) async {
  final d = <String, dynamic>{};
  final r = await _formulario(
    context,
    'Añadir curso',
    d,
    (_) => [
      _texto(
        d,
        'curso',
        'Nombre del curso',
        obligatorio: true,
        validar: (v) =>
            cursosAlumno(alumno).any((c) => c.toLowerCase() == v.toLowerCase())
            ? 'El curso ya está registrado.'
            : null,
      ),
    ],
  );
  return r?['curso'];
}
