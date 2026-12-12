class Ugel {
  const Ugel({
    required this.id,
    required this.nombre,
    required this.dre,
    required this.region,
    this.provisional = false,
  });

  final String id, nombre, dre, region;
  final bool provisional;

  factory Ugel.desdeJson(Map<String, dynamic> fila) => Ugel(
    id: fila['id'] as String,
    nombre: fila['nombre'] as String,
    dre: fila['dre'] as String,
    region: fila['region'] as String,
    provisional: fila['provisional'] == true,
  );
}
