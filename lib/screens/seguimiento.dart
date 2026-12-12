import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/alumnos.dart';
import '../models/aula.dart';
import '../models/perfil_ugel.dart';
import '../services/telefono.dart'
    if (dart.library.js_interop) '../services/telefono_web.dart';
import '../widgets/controles.dart';
import '../widgets/pagina.dart';
import '../widgets/transiciones.dart';
import 'fichas.dart';

Future<bool> _guardar(BuildContext context, Aula aula, Registro dato) async {
  try {
    await aula.registrar('alumnos', dato);
    if (context.mounted && !aula.almacen.persistente) {
      avisar(context, 'Solo se guardó en esta sesión.');
    }
    return true;
  } catch (_) {
    if (context.mounted) {
      avisar(context, 'No se pudo guardar. Revisa el almacenamiento.');
    }
    return false;
  }
}

String _grupo(Registro a) =>
    '${a["nivel"]} · ${a["grado"]} ${a["seccion"] ?? ""}';
Widget _nivel(BuildContext context, String valor) {
  final c = Theme.of(context).colorScheme;
  return CircleAvatar(
    backgroundColor: valor == 'C' ? c.errorContainer : c.secondaryContainer,
    foregroundColor: valor == 'C' ? c.onErrorContainer : c.onSecondaryContainer,
    child: Text(
      valor == 'Sin notas' ? '—' : valor,
      style: const TextStyle(fontWeight: FontWeight.bold),
    ),
  );
}

class Seguimiento extends StatefulWidget {
  const Seguimiento(this.aula, this.perfil, {super.key});
  final Aula aula;
  final PerfilUgel perfil;
  @override
  State<Seguimiento> createState() => _SeguimientoState();
}

class _SeguimientoState extends State<Seguimiento> {
  String buscar = '';
  bool riesgo = false;
  void abrir(String id) => Navigator.push(
    context,
    rutaSuave(context, (_) => _Perfil(widget.aula, widget.perfil, id)),
  );
  Future<void> nuevo() async {
    final a = await fichaAlumno(context, widget.perfil);
    if (!mounted || a == null) return;
    if (await _guardar(context, widget.aula, a) && mounted) abrir(a['id']);
  }

  @override
  Widget build(BuildContext context) {
    final alumnos = widget.aula.lista('alumnos');
    final alertados = alumnos.where((a) => alertas(a).isNotEmpty).length;
    final visibles = alumnos.where(
      (a) =>
          (!riesgo || alertas(a).isNotEmpty) &&
          '${a["nombre"]} ${_grupo(a)}'.toLowerCase().contains(buscar),
    );
    return ContenidoPagina([
      Portada('Mi aula', widget.aula.ugel, breve: true),
      Agregar('Añadir alumno', nuevo),
      if (alumnos.isEmpty)
        Bloque([
          const Icon(Icons.groups_outlined, size: 36),
          const Text(
            'Agrega a tu primer estudiante para registrar sus cursos, actividades y familiares.',
          ),
          TextButton.icon(
            icon: const Icon(Icons.add_rounded),
            label: const Text('Cargar tres ejemplos ficticios'),
            onPressed: () async {
              try {
                await widget.aula.guardarLista('alumnos', ejemplosClase());
              } catch (_) {
                if (context.mounted) avisar(context, 'No se pudo guardar.');
              }
            },
          ),
        ])
      else ...[
        TextField(
          decoration: const InputDecoration(
            labelText: 'Buscar alumno, grado o sección',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => buscar = v.trim().toLowerCase()),
        ),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text('Todos · ${alumnos.length}'),
              selected: !riesgo,
              onSelected: (_) => setState(() => riesgo = false),
            ),
            ChoiceChip(
              label: Text('En riesgo · $alertados'),
              selected: riesgo,
              onSelected: (_) => setState(() => riesgo = true),
            ),
          ],
        ),
        if (visibles.isEmpty) const Text('No hay coincidencias.'),
        for (final a in visibles)
          EntradaSuave(
            key: ValueKey(a['id']),
            child: Card(
              child: ListTile(
                leading: _nivel(context, promedioAlumno(a)),
                title: Text(a['nombre']),
                subtitle: Text(
                  '${_grupo(a)}\n${estadoAlumno(a)}${a["demo"] == true ? " · Ejemplo" : ""}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => abrir(a['id']),
              ),
            ),
          ),
      ],
    ]);
  }
}

class _Perfil extends StatelessWidget {
  const _Perfil(this.aula, this.perfil, this.id);
  final Aula aula;
  final PerfilUgel perfil;
  final String id;
  Future<void> editarContacto(
    BuildContext context,
    Registro a, [
    Registro? original,
  ]) async {
    final nuevo = await fichaFamiliar(context, original);
    if (!context.mounted || nuevo == null) return;
    final lista = familia(a)..removeWhere((r) => r['id'] == nuevo['id']);
    await _guardar(context, aula, {
      ...a,
      'familia': [...lista, nuevo],
    });
  }

  Future<void> contactar(BuildContext context, Registro a) async {
    if (familia(a).isEmpty) {
      await editarContacto(context, a);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Contactar familiar'),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Elige un contacto. La llamada se confirma en tu aplicación de teléfono.',
            ),
          ),
          for (final f in familia(a))
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${f["nombre"]} · ${f["parentesco"]}'),
                  SelectableText(f['telefono']),
                  Wrap(
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.call_outlined),
                        label: const Text('Llamar'),
                        onPressed: () async {
                          final numero = (f['telefono'] as String).replaceAll(
                            RegExp(r'[ ()-]'),
                            '',
                          );
                          final ok = await marcar(numero);
                          if (!ok && ctx.mounted) {
                            Navigator.pop(ctx);
                            if (context.mounted) {
                              avisar(
                                context,
                                'Usa Copiar número en este dispositivo.',
                              );
                            }
                          }
                        },
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.copy),
                        label: const Text('Copiar número'),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: f['telefono']),
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            avisar(context, 'Número copiado.');
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: aula,
    builder: (context, _) {
      final a = aula.lista('alumnos').where((v) => v['id'] == id).firstOrNull;
      if (a == null) return const SizedBox.shrink();
      final t = Theme.of(context);
      final riesgo = alertas(a);
      final parcial = cursosAlumno(a)
          .any((c) => pesoTotal(notas(a, c)) < 10000);
      return Pagina(
        'Ficha del alumno',
        [
          Portada(a['nombre'], _grupo(a), breve: true),
          Bloque([
            Text(
              'Promedio ${parcial ? "parcial" : "general"} · ${promedioAlumno(a)}',
              style: t.textTheme.titleLarge,
            ),
            Text(
              estadoAlumno(a),
              style: t.textTheme.titleMedium!.copyWith(
                color: riesgo.isEmpty
                    ? t.colorScheme.secondary
                    : t.colorScheme.error,
              ),
            ),
            if (riesgo.isNotEmpty)
              Text('Revisar el nivel C en ${riesgo.join(", ")}.'),
            if (parcial)
              const Text(
                'Solo se consideran los cursos que tienen notas. Faltan actividades o cursos por evaluar.',
              ),
            if (riesgo.isNotEmpty || familia(a).isNotEmpty)
              FilledButton.tonalIcon(
                icon: const Icon(Icons.call_outlined),
                onPressed: () => contactar(context, a),
                label: Text(
                  familia(a).isEmpty
                      ? 'Registrar familiar para contactar'
                      : 'Contactar familiar',
                ),
              ),
            const ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('Cómo se calcula'),
              children: [Text(criterioPromedio)],
            ),
            for (final (clave, nombre) in [
              ('edad', 'Edad'),
              ('codigo', 'Código'),
              ('observacion', 'Observaciones'),
            ])
              if ((a[clave] ?? '') != '') Text('$nombre · ${a[clave]}'),
          ]),
          Text('Cursos', style: t.textTheme.titleLarge),
          for (final curso in cursosAlumno(a))
            Card(
              child: ListTile(
                leading: _nivel(context, letra(valorCurso(a, curso))),
                title: Text(curso),
                subtitle: Text(
                  '${notas(a, curso).length} actividades · ${porcentaje(pesoTotal(notas(a, curso)))} del peso',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  rutaSuave(context, (_) => _Curso(aula, id, curso)),
                ),
              ),
            ),
          Agregar('Añadir curso', () async {
            final c = await nuevoCurso(context, a);
            if (context.mounted && c != null) {
              await _guardar(context, aula, {
                ...a,
                'extras': [...?a['extras'] as List?, c],
              });
            }
          }),
          Text('Familia', style: t.textTheme.titleLarge),
          for (final f in familia(a))
            Card(
              child: ListTile(
                title: Text(f['nombre']),
                subtitle: Text(
                  '${f["parentesco"]} · ${f["telefono"]}${(f["dni"] ?? "").isEmpty ? "" : "\nDNI registrado · ••••••••"}',
                ),
                onTap: () => editarContacto(context, a, f),
                trailing: IconButton(
                  tooltip: 'Eliminar familiar',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () async {
                    if (await confirmarBorrado(context, f['nombre']) &&
                        context.mounted) {
                      await _guardar(context, aula, {
                        ...a,
                        'familia': familia(a)
                          ..removeWhere((r) => r['id'] == f['id']),
                      });
                    }
                  },
                ),
              ),
            ),
          Agregar('Añadir familiar', () => editarContacto(context, a)),
          TextButton.icon(
            icon: const Icon(Icons.delete_outline),
            label: const Text('Eliminar alumno'),
            onPressed: () async {
              if (!await confirmarBorrado(
                context,
                '${a["nombre"]}, todas sus notas y sus contactos familiares.',
              )) {
                return;
              }
              try {
                await aula.quitar('alumnos', id);
                if (context.mounted) Navigator.pop(context);
              } catch (_) {
                if (context.mounted) avisar(context, 'No se pudo eliminar.');
              }
            },
          ),
        ],
        acciones: [
          IconButton(
            tooltip: 'Editar alumno',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final editado = await fichaAlumno(context, perfil, a);
              if (context.mounted && editado != null) {
                await _guardar(context, aula, editado);
              }
            },
          ),
        ],
      );
    },
  );
}

class _Curso extends StatelessWidget {
  const _Curso(this.aula, this.id, this.curso);
  final Aula aula;
  final String id, curso;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: aula,
    builder: (context, _) {
      final a = aula.lista('alumnos').firstWhere((v) => v['id'] == id);
      final actividades = notas(a, curso);
      final suma = pesoTotal(actividades);
      Future<void> editar([Registro? nota]) async {
        if (nota == null && suma >= 10000) {
          avisar(
            context,
            'El peso ya suma 100 %. Edita una actividad para liberar peso.',
          );
          return;
        }
        final cambio = await fichaActividad(context, a, curso, nota);
        if (cambio == null || !context.mounted) return;
        final resto = notas(a)..removeWhere((r) => r['id'] == cambio['id']);
        final nuevo = {
          ...a,
          'notas': [...resto, cambio],
        };
        final ok = await _guardar(context, aula, nuevo);
        if (context.mounted && ok) {
          avisar(
            context,
            alertas(nuevo).contains(curso)
                ? 'Alerta de riesgo · Nivel C en $curso.'
                : 'Nota guardada · ${letra(valorCurso(nuevo, curso))} en $curso.',
          );
        }
      }

      return Pagina('Notas del curso', [
        Portada(curso, a['nombre'], breve: true),
        Bloque([
          Text(
            'Promedio ${suma == 10000 ? "final" : "parcial"} · ${letra(valorCurso(a, curso))}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          LinearProgressIndicator(
            value: suma / 10000,
            minHeight: 7,
            borderRadius: BorderRadius.circular(6),
          ),
          Text('Peso registrado · ${porcentaje(suma)}'),
          if (suma < 10000)
            Text('Falta ${porcentaje(10000 - suma)} para cerrar el curso.'),
          if (alertas(a).contains(curso))
            Text(
              'En riesgo · Revisa las evidencias con la familia.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ]),
        Agregar('Añadir nota', editar),
        if (actividades.isEmpty) const Text('Todavía no hay actividades.'),
        for (final n in actividades)
          Card(
            child: ListTile(
              leading: _nivel(context, n['nota']),
              title: Text(n['titulo']),
              subtitle: Text(
                '${n["tipo"]} · ${porcentaje(n["peso"])}\n${n["fecha"] ?? "Fecha pendiente"}${(n["comentario"] ?? "").isEmpty ? "" : "\n${n["comentario"]}"}',
              ),
              onTap: () => editar(n),
              trailing: IconButton(
                tooltip: 'Quitar nota',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  if (await confirmarBorrado(context, n['titulo']) &&
                      context.mounted) {
                    await _guardar(context, aula, {
                      ...a,
                      'notas': notas(a)..removeWhere((r) => r['id'] == n['id']),
                    });
                  }
                },
              ),
            ),
          ),
        if (actividades.isNotEmpty)
          const Text('Toca una actividad para editar su nota o su peso.'),
      ]);
    },
  );
}
