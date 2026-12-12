import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../models/perfil_ugel.dart';

/// Cada perfil se guarda en una sola operación bajo el código oficial de la UGEL.
class Almacenamiento {
  Almacenamiento([this._caja]);

  final Box<String>? _caja;
  final _temporales = <String, String>{};
  bool get persistente => _caja != null;

  static Future<Almacenamiento> abrir() async {
    try {
      return Almacenamiento(await Hive.openBox<String>('amauta_perfiles'));
    } catch (_) {
      return Almacenamiento();
    }
  }

  PerfilUgel leer(String id) {
    final texto = _temporales[id] ?? _caja?.get(id);
    if (texto == null) return PerfilUgel();
    return PerfilUgel.desdeJson(jsonDecode(texto) as Map<String, dynamic>);
  }

  Future<bool> guardar(String id, PerfilUgel perfil) async {
    if (perfil.error != null) throw ArgumentError(perfil.error);
    final texto = jsonEncode(perfil.aJson());
    if (_caja != null) {
      try {
        await _caja.put(id, texto);
        _temporales.remove(id);
        return true;
      } catch (_) {
        // Una cuota agotada no debe borrar el trabajo de esta sesión.
      }
    }
    _temporales[id] = texto;
    return false;
  }
}
