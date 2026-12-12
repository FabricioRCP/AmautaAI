import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/ugel.dart';
import '../services/almacenamiento.dart';

// ESCALE, padrón del 11/09/2026. El asterisco de la fuente indica inscripción provisional.
// https://escale.minedu.gob.pe/documents/10156/3363679/Relacion+de+DRE+y+UGEL.xlsx
Future<List<Ugel>> cargarUgeles() async {
  final texto = await rootBundle.loadString('assets/data/ugeles.json');
  final datos = (jsonDecode(texto) as List).cast<Map<String, dynamic>>();
  return datos.map(Ugel.desdeJson).toList(growable: false);
}

String _normalizar(String texto) => texto
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll(RegExp('[úü]'), 'u')
    .replaceAll('ñ', 'n')
    .replaceAll(RegExp('[^a-z0-9]+'), ' ')
    .trim();

class DirectorioUgel {
  DirectorioUgel(this.ugeles, {this._historial, Almacenamiento? perfiles})
    : perfiles = perfiles ?? Almacenamiento() {
    final ids =
        _historial?.get('recientes')?.whereType<String>() ?? const <String>[];
    recientes.addAll(ids.where(_porId.containsKey).map((id) => _porId[id]!));
  }

  final List<Ugel> ugeles;
  final Almacenamiento perfiles;
  final Box<List>? _historial;
  final recientes = <Ugel>[];
  late final _porId = {for (final u in ugeles) u.id: u};
  late final regiones = ugeles.map((u) => u.region).toSet().toList();
  late final _indice = {
    for (final u in ugeles) u: _normalizar('${u.nombre} ${u.dre} ${u.region}'),
  };

  static Future<DirectorioUgel> cargar() async {
    final datos = await cargarUgeles();
    try {
      await Hive.initFlutter();
      final perfiles = await Almacenamiento.abrir();
      Box<List>? historial;
      try {
        historial = await Hive.openBox<List>('amauta_ugel');
      } catch (_) {
        // La lista de recientes puede fallar independientemente de los perfiles.
      }
      return DirectorioUgel(datos, historial: historial, perfiles: perfiles);
    } catch (_) {
      // Si el navegador limita el almacenamiento, conservamos la sesión.
      return DirectorioUgel(datos);
    }
  }

  List<Ugel> buscar(String consulta, String? region) {
    final palabras = _normalizar(consulta).split(' ');
    return ugeles.where((u) {
      if (region != null && u.region != region) return false;
      return palabras.every((p) => _indice[u]!.contains(p) || u.id == p);
    }).toList();
  }

  Future<bool> recordar(Ugel ugel) async {
    recientes.removeWhere((u) => u.id == ugel.id);
    recientes.insert(0, ugel);
    if (recientes.length > 3) recientes.removeLast();
    if (_historial == null) return false;
    try {
      await _historial.put('recientes', recientes.map((u) => u.id).toList());
      return true;
    } catch (_) {
      return false;
    }
  }
}
