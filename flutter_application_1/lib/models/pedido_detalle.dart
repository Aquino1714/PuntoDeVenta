class PedidoDetalle {
  final int? pedidoDetId;
  final int pedidoDetPedidoId;
  final int pedidoDetProductoId;
  final int? pedidoDetVarianteId;
  final int pedidoDetCantidad;

  const PedidoDetalle({
    this.pedidoDetId,
    required this.pedidoDetPedidoId,
    required this.pedidoDetProductoId,
    this.pedidoDetVarianteId,
    required this.pedidoDetCantidad,
  });

  factory PedidoDetalle.fromMap(Map<String, dynamic> map) {
    int? parseNullableInt(dynamic value) {
      if (value == null) return null;
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value.toString());
    }

    int parseInt(dynamic value, {int fallback = 0}) {
      return parseNullableInt(value) ?? fallback;
    }

    return PedidoDetalle(
      pedidoDetId: parseNullableInt(map['pedido_det_id']),
      pedidoDetPedidoId: parseInt(map['pedido_det_pedido_id']),
      pedidoDetProductoId: parseInt(map['pedido_det_producto_id']),
      pedidoDetVarianteId: parseNullableInt(map['pedido_det_variante_id']),
      pedidoDetCantidad: parseInt(map['pedido_det_cantidad']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (pedidoDetId != null) 'pedido_det_id': pedidoDetId,
      'pedido_det_pedido_id': pedidoDetPedidoId,
      'pedido_det_producto_id': pedidoDetProductoId,
      'pedido_det_variante_id': pedidoDetVarianteId,
      'pedido_det_cantidad': pedidoDetCantidad,
    };
  }

  PedidoDetalle copyWith({
    int? pedidoDetId,
    int? pedidoDetPedidoId,
    int? pedidoDetProductoId,
    int? pedidoDetVarianteId,
    int? pedidoDetCantidad,
  }) {
    return PedidoDetalle(
      pedidoDetId: pedidoDetId ?? this.pedidoDetId,
      pedidoDetPedidoId: pedidoDetPedidoId ?? this.pedidoDetPedidoId,
      pedidoDetProductoId: pedidoDetProductoId ?? this.pedidoDetProductoId,
      pedidoDetVarianteId: pedidoDetVarianteId ?? this.pedidoDetVarianteId,
      pedidoDetCantidad: pedidoDetCantidad ?? this.pedidoDetCantidad,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PedidoDetalle &&
        other.pedidoDetId == pedidoDetId &&
        other.pedidoDetPedidoId == pedidoDetPedidoId &&
        other.pedidoDetProductoId == pedidoDetProductoId &&
        other.pedidoDetVarianteId == pedidoDetVarianteId &&
        other.pedidoDetCantidad == pedidoDetCantidad;
  }

  @override
  int get hashCode => Object.hash(
        pedidoDetId,
        pedidoDetPedidoId,
        pedidoDetProductoId,
        pedidoDetVarianteId,
        pedidoDetCantidad,
      );
}