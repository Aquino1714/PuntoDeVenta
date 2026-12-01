class VentaDetalle {
  final int? detalleId;
  final int detalleVentaId;
  final int? detalleProductoId;
  final String detalleNombreProducto;
  final int detalleCantidad;
  final double detallePrecioUnitario;
  final double detalleSubtotal;

  const VentaDetalle({
    this.detalleId,
    required this.detalleVentaId,
    this.detalleProductoId,
    required this.detalleNombreProducto,
    required this.detalleCantidad,
    required this.detallePrecioUnitario,
    required this.detalleSubtotal,
  });

  factory VentaDetalle.fromMap(Map<String, dynamic> map) {
    final cant = (map['detalle_cantidad'] as num?)?.toInt() ?? 1;
    final precio = (map['detalle_precio_unitario'] as num?)?.toDouble() ?? 0.0;
    return VentaDetalle(
      detalleId: map['detalle_id'] as int?,
      detalleVentaId: map['detalle_venta_id'] as int,
      detalleProductoId: map['detalle_producto_id'] as int?,
      detalleNombreProducto:
          map['detalle_nombre_producto'] as String? ?? 'Producto',
      detalleCantidad: cant,
      detallePrecioUnitario: precio,
      detalleSubtotal:
          (map['detalle_subtotal'] as num?)?.toDouble() ?? (cant * precio),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (detalleId != null) 'detalle_id': detalleId,
      'detalle_venta_id': detalleVentaId,
      if (detalleProductoId != null) 'detalle_producto_id': detalleProductoId,
      'detalle_nombre_producto': detalleNombreProducto,
      'detalle_cantidad': detalleCantidad,
      'detalle_precio_unitario': detallePrecioUnitario,
      'detalle_subtotal': detalleSubtotal,
    };
  }

  VentaDetalle copyWith({
    int? detalleId,
    int? detalleVentaId,
    int? detalleProductoId,
    String? detalleNombreProducto,
    int? detalleCantidad,
    double? detallePrecioUnitario,
    double? detalleSubtotal,
  }) {
    return VentaDetalle(
      detalleId: detalleId ?? this.detalleId,
      detalleVentaId: detalleVentaId ?? this.detalleVentaId,
      detalleProductoId: detalleProductoId ?? this.detalleProductoId,
      detalleNombreProducto:
          detalleNombreProducto ?? this.detalleNombreProducto,
      detalleCantidad: detalleCantidad ?? this.detalleCantidad,
      detallePrecioUnitario:
          detallePrecioUnitario ?? this.detallePrecioUnitario,
      detalleSubtotal: detalleSubtotal ?? this.detalleSubtotal,
    );
  }
}