import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../services/almacenamiento.dart';

typedef Registro = Map<String, dynamic>;

String identificador() =>
    DateTime.now().microsecondsSinceEpoch.toRadixString(36);

class Documento {
  Documento(this.id, this.datos);
  final String id;
  final Registro datos;
  String get tipo => datos['tipo'];
  String get titulo => datos['titulo'];
  String get grupo => datos['grupo'];
  String get curso => datos['curso'];
  String get nombre => '$tipo - $curso - $grupo - ${datos["codigo"]}.pdf'
      .replaceAll(RegExp(r'[/\\:*?"<>|]'), '-');
  Uint8List get bytes => base64Decode(datos['contenido']);
}

/// Una biblioteca y un registro de clase independientes por código de UGEL.
class Aula extends ChangeNotifier {
  Aula(this.codigo, this.ugel, this.almacen);
  final String codigo, ugel;
  final Almacenamiento almacen;
  String get raiz => 'aula/$codigo/';
  List<Registro> lista(String tipo) =>
      (jsonDecode(almacen.texto('$raiz$tipo') ?? '[]') as List)
          .cast<Registro>();
  List<Documento> get documentos {
    final archivos = [
      for (final id in almacen.claves('${raiz}pdf/'))
        Documento(id, jsonDecode(almacen.texto(id)!)),
    ];
    archivos.sort((a, b) => b.id.compareTo(a.id));
    return archivos;
  }

  int get cantidadPdf => almacen.claves('${raiz}pdf/').length;
  Future<void> guardarLista(String tipo, List<Registro> registros) async {
    await almacen.escribir({'$raiz$tipo': jsonEncode(registros)});
    notifyListeners();
  }

  Future<void> registrar(String tipo, Registro valor) async {
    final registros = lista(tipo);
    final i = registros.indexWhere((r) => r['id'] == valor['id']);
    if (i < 0) {
      registros.insert(0, valor);
    } else {
      registros[i] = valor;
    }
    await guardarLista(tipo, registros);
  }

  Future<void> quitar(String tipo, String id) async {
    await guardarLista(tipo, lista(tipo)..removeWhere((r) => r['id'] == id));
  }

  Future<void> guardarPdf(
    List<Documento> docs, {
    List<Registro>? ejemplos,
  }) async {
    await almacen.escribir({
      for (final d in docs) d.id: jsonEncode(d.datos),
      if (ejemplos != null) '${raiz}aprendizaje': jsonEncode(ejemplos),
    });
    notifyListeners();
  }

  Future<void> quitarPdf(Documento doc) async {
    await almacen.borrar(doc.id);
    notifyListeners();
  }
}
