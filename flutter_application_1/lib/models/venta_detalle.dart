class VentaDetalle {
  final int? ventaDetId;
  final int ventaDetVentaId;
  final int ventaDetProductoId;
  final int? ventaDetVarianteId;
  final int ventaDetCantidad;
  final double ventaDetPrecioUnitario;
  final double ventaDetSubtotal;

  const VentaDetalle({
    this.ventaDetId,
    required this.ventaDetVentaId,
    required this.ventaDetProductoId,
    this.ventaDetVarianteId,
    required this.ventaDetCantidad,
    required this.ventaDetPrecioUnitario,
    required this.ventaDetSubtotal,
  });

  factory VentaDetalle.fromMap(Map<String, dynamic> map) {
    return VentaDetalle(
      ventaDetId: map['venta_det_id'] as int?,
      ventaDetVentaId: map['venta_det_venta_id'] as int,
      ventaDetProductoId: map['venta_det_producto_id'] as int,
      ventaDetVarianteId: map['venta_det_variante_id'] as int?,
      ventaDetCantidad: map['venta_det_cantidad'] as int? ?? 0,
      ventaDetPrecioUnitario:
          (map['venta_det_precio_unitario'] as num?)?.toDouble() ?? 0.0,
      ventaDetSubtotal: (map['venta_det_subtotal'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (ventaDetId != null) 'venta_det_id': ventaDetId,
      'venta_det_venta_id': ventaDetVentaId,
      'venta_det_producto_id': ventaDetProductoId,
      'venta_det_variante_id': ventaDetVarianteId,
      'venta_det_cantidad': ventaDetCantidad,
      'venta_det_precio_unitario': ventaDetPrecioUnitario,
      'venta_det_subtotal': ventaDetSubtotal,
    };
  }

  VentaDetalle copyWith({
    int? ventaDetId,
    int? ventaDetVentaId,
    int? ventaDetProductoId,
    int? ventaDetVarianteId,
    int? ventaDetCantidad,
    double? ventaDetPrecioUnitario,
    double? ventaDetSubtotal,
  }) {
    return VentaDetalle(
      ventaDetId: ventaDetId ?? this.ventaDetId,
      ventaDetVentaId: ventaDetVentaId ?? this.ventaDetVentaId,
      ventaDetProductoId: ventaDetProductoId ?? this.ventaDetProductoId,
      ventaDetVarianteId: ventaDetVarianteId ?? this.ventaDetVarianteId,
      ventaDetCantidad: ventaDetCantidad ?? this.ventaDetCantidad,
      ventaDetPrecioUnitario:
          ventaDetPrecioUnitario ?? this.ventaDetPrecioUnitario,
      ventaDetSubtotal: ventaDetSubtotal ?? this.ventaDetSubtotal,
    );
  }
}