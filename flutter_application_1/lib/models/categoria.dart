class Categoria {
  final int? id;
  final int negocioId;
  final String nombre;
  final String? descripcion;

  const Categoria({
    this.id,
    required this.negocioId,
    required this.nombre,
    this.descripcion,
  });

  // Convierte una fila de SQLite en un objeto Categoria
  factory Categoria.fromMap(Map<String, Object?> m) => Categoria(
        id: m['cat_id'] as int?,
        negocioId: m['cat_negocio_id'] as int,
        nombre: m['cat_nombre'] as String,
        descripcion: m['cat_descripcion'] as String?,
      );

  // Convierte el objeto en una fila lista para guardar
  Map<String, Object?> toMap() => {
        if (id != null) 'cat_id': id,
        'cat_negocio_id': negocioId,
        'cat_nombre': nombre,
        'cat_descripcion': descripcion,
      };
}