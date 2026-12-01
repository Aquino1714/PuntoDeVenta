class ProductoBd {
  final int? id;
  final int negocioId;
  final int? categoriaId;
  final String nombre;
  final String? descripcion;
  final String? imagen;
  final String? codigoBarras;
  final double precioVenta;
  final double precioCosto;
  final int unidades;
  final bool activo;

  const ProductoBd({
    this.id,
    required this.negocioId,
    this.categoriaId,
    required this.nombre,
    this.descripcion,
    this.imagen,
    this.codigoBarras,
    this.precioVenta = 0,
    this.precioCosto = 0,
    this.unidades = 0,
    this.activo = true,
  });

  /// Copia con el id que asigna el repositorio al insertar.
  ProductoBd conId(int id) => ProductoBd(
        id: id,
        negocioId: negocioId,
        categoriaId: categoriaId,
        nombre: nombre,
        descripcion: descripcion,
        imagen: imagen,
        codigoBarras: codigoBarras,
        precioVenta: precioVenta,
        precioCosto: precioCosto,
        unidades: unidades,
        activo: activo,
      );

  factory ProductoBd.fromMap(Map<String, Object?> m) => ProductoBd(
        id: m['prod_id'] as int?,
        negocioId: m['prod_negocio_id'] as int,
        categoriaId: m['prod_categoria_id'] as int?,
        nombre: m['prod_nombre'] as String,
        descripcion: m['prod_descripcion'] as String?,
        imagen: m['prod_imagen'] as String?,
        codigoBarras: m['prod_codigo_barras'] as String?,
        precioVenta: (m['prod_precio_venta'] as num? ?? 0).toDouble(),
        precioCosto: (m['prod_precio_costo'] as num? ?? 0).toDouble(),
        unidades: m['prod_unidades'] as int? ?? 0,
        activo: (m['prod_activo'] as int? ?? 1) == 1,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'prod_id': id,
        'prod_negocio_id': negocioId,
        'prod_categoria_id': categoriaId,
        'prod_nombre': nombre,
        'prod_descripcion': descripcion,
        'prod_imagen': imagen,
        'prod_codigo_barras': codigoBarras,
        'prod_precio_venta': precioVenta,
        'prod_precio_costo': precioCosto,
        'prod_unidades': unidades,
        'prod_activo': activo ? 1 : 0,
      };
}