import '../data/grados.dart';

/// Se edita una copia del perfil. Los datos del grupo son agregados.
class PerfilUgel {
  PerfilUgel();

  String zona = '';
  String estudiantes = '';
  int? total;
  final porNivel = <String, int>{};
  int? edadMinima;
  int? edadMaxima;
  final grados = <String, Set<String>>{};
  String tipo = '';
  String lengua = '';
  String otraLengua = '';
  bool? bilingue;
  final refuerzos = <String>[];
  final logros = <String, String>{};
  bool pendienteEvaluar = false;
  bool? internet;
  bool? electricidad;
  bool? impresora;
  String fuentes = '';
  int? minutos;

  bool get especificarLengua =>
      lengua == 'Otra' || lengua == 'Lengua amazónica';

  String get lenguaCompleta => especificarLengua && otraLengua.trim().isNotEmpty
      ? otraLengua.trim()
      : lengua;

  int get sumaNiveles => porNivel.values.fold(0, (a, b) => a + b);

  String? get errorCantidad {
    if (total == 0) return 'El total debe ser mayor que cero.';
    if (total == null || porNivel.isEmpty) return null;
    if (sumaNiveles > total!) {
      return 'La suma por niveles ($sumaNiveles) supera el total ($total).';
    }
    if (porNivel.length == ciclosPorNivel.length && sumaNiveles != total) {
      return 'La suma de los tres niveles ($sumaNiveles) debe coincidir con el total ($total).';
    }
    return null;
  }

  String? get errorEdad {
    if (edadMinima != null && edadMaxima != null && edadMinima! > edadMaxima!) {
      return 'La edad mínima debe ser menor o igual a la máxima.';
    }
    return null;
  }

  String? get errorTiempo => minutos == 0 ? 'Indica al menos un minuto.' : null;

  String? get error => errorCantidad ?? errorEdad ?? errorTiempo;

  // Cada par corresponde a una tarjeta del formulario.
  List<bool> get avances => [
    zona.trim().isNotEmpty,
    estudiantes.trim().isNotEmpty,
    total != null && errorCantidad == null,
    edadMinima != null && edadMaxima != null && errorEdad == null,
    grados.values.any((g) => g.isNotEmpty),
    tipo.isNotEmpty,
    lengua.isNotEmpty &&
        (lengua != 'Otra' || otraLengua.trim().isNotEmpty) &&
        bilingue != null,
    internet != null && electricidad != null && impresora != null,
    refuerzos.isNotEmpty,
    logros.isNotEmpty || pendienteEvaluar,
    fuentes.trim().isNotEmpty,
    minutos != null && errorTiempo == null,
  ];

  int get completos => avances.where((dato) => dato).length;
  int get porcentaje => (100 * completos / avances.length).round();

  List<String> get gradosElegidos => [
    for (final nivel in ciclosPorNivel.entries)
      for (final ciclo in nivel.value.entries)
        if (ciclo.value.any((g) => grados[nivel.key]?.contains(g) == true))
          '${nivel.key} · Ciclo ${ciclo.key} · ${ciclo.value.where((g) => grados[nivel.key]!.contains(g)).join(', ')}',
  ];

  Map<String, dynamic> aJson() => {
    if (zona.trim().isNotEmpty) 'zona': zona.trim(),
    if (estudiantes.trim().isNotEmpty) 'estudiantes': estudiantes.trim(),
    'total': ?total,
    if (porNivel.isNotEmpty) 'porNivel': porNivel,
    'edadMinima': ?edadMinima,
    'edadMaxima': ?edadMaxima,
    if (grados.values.any((g) => g.isNotEmpty))
      'grados': {
        for (final g in grados.entries)
          if (g.value.isNotEmpty) g.key: g.value.toList(),
      },
    if (tipo.isNotEmpty) 'tipo': tipo,
    if (lengua.isNotEmpty) 'lengua': lengua,
    if (especificarLengua && otraLengua.trim().isNotEmpty)
      'otraLengua': otraLengua.trim(),
    'bilingue': ?bilingue,
    if (refuerzos.isNotEmpty) 'refuerzos': refuerzos,
    if (logros.isNotEmpty) 'logros': logros,
    if (pendienteEvaluar) 'pendienteEvaluar': true,
    'internet': ?internet,
    'electricidad': ?electricidad,
    'impresora': ?impresora,
    if (fuentes.trim().isNotEmpty) 'fuentes': fuentes.trim(),
    'minutos': ?minutos,
  };

  factory PerfilUgel.desdeJson(Map<String, dynamic> datos) {
    final perfil = PerfilUgel()
      ..zona = datos['zona'] ?? ''
      ..estudiantes = datos['estudiantes'] ?? ''
      ..total = datos['total']
      ..edadMinima = datos['edadMinima']
      ..edadMaxima = datos['edadMaxima']
      ..tipo = datos['tipo'] ?? ''
      ..lengua = datos['lengua'] ?? ''
      ..otraLengua = datos['otraLengua'] ?? ''
      ..bilingue = datos['bilingue']
      ..pendienteEvaluar = datos['pendienteEvaluar'] ?? false
      ..internet = datos['internet']
      ..electricidad = datos['electricidad']
      ..impresora = datos['impresora']
      ..fuentes = datos['fuentes'] ?? ''
      ..minutos = datos['minutos'];
    perfil.porNivel.addAll(Map<String, int>.from(datos['porNivel'] ?? {}));
    perfil.refuerzos.addAll(List<String>.from(datos['refuerzos'] ?? []));
    perfil.logros.addAll(Map<String, String>.from(datos['logros'] ?? {}));
    final seleccion = Map<String, dynamic>.from(datos['grados'] ?? {});
    for (final entrada in seleccion.entries) {
      perfil.grados[entrada.key] = Set<String>.from(entrada.value);
    }
    return perfil;
  }
}
