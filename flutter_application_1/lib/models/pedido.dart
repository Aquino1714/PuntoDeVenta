class Pedido {
  final int? pedidoId;
  final int pedidoNegocioId;
  final int pedidoClienteId;
  final String? pedidoFolio;
  final String pedidoFecha;
  final String? pedidoFechaEntrega;
  final double pedidoAnticipo;
  final double? pedidoTotalEstimado;
  final String pedidoEstado;
  final String? pedidoNotas;

  const Pedido({
    this.pedidoId,
    required this.pedidoNegocioId,
    required this.pedidoClienteId,
    this.pedidoFolio,
    required this.pedidoFecha,
    this.pedidoFechaEntrega,
    this.pedidoAnticipo = 0.0,
    this.pedidoTotalEstimado,
    this.pedidoEstado = 'pendiente',
    this.pedidoNotas,
  });

  factory Pedido.fromMap(Map<String, dynamic> map) {
    return Pedido(
      pedidoId: map['pedido_id'] as int?,
      pedidoNegocioId: map['pedido_negocio_id'] as int,
      pedidoClienteId: map['pedido_cliente_id'] as int,
      pedidoFolio: map['pedido_folio'] as String?,
      pedidoFecha: map['pedido_fecha'] as String? ?? '',
      pedidoFechaEntrega: map['pedido_fecha_entrega'] as String?,
      pedidoAnticipo: (map['pedido_anticipo'] as num?)?.toDouble() ?? 0.0,
      pedidoTotalEstimado: (map['pedido_total_estimado'] as num?)?.toDouble(),
      pedidoEstado: map['pedido_estado'] as String? ?? 'pendiente',
      pedidoNotas: map['pedido_notas'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (pedidoId != null) 'pedido_id': pedidoId,
      'pedido_negocio_id': pedidoNegocioId,
      'pedido_cliente_id': pedidoClienteId,
      'pedido_folio': pedidoFolio,
      'pedido_fecha': pedidoFecha,
      'pedido_fecha_entrega': pedidoFechaEntrega,
      'pedido_anticipo': pedidoAnticipo,
      'pedido_total_estimado': pedidoTotalEstimado,
      'pedido_estado': pedidoEstado,
      'pedido_notas': pedidoNotas,
    };
  }

  Pedido copyWith({
    int? pedidoId,
    int? pedidoNegocioId,
    int? pedidoClienteId,
    String? pedidoFolio,
    String? pedidoFecha,
    String? pedidoFechaEntrega,
    double? pedidoAnticipo,
    double? pedidoTotalEstimado,
    String? pedidoEstado,
    String? pedidoNotas,
  }) {
    return Pedido(
      pedidoId: pedidoId ?? this.pedidoId,
      pedidoNegocioId: pedidoNegocioId ?? this.pedidoNegocioId,
      pedidoClienteId: pedidoClienteId ?? this.pedidoClienteId,
      pedidoFolio: pedidoFolio ?? this.pedidoFolio,
      pedidoFecha: pedidoFecha ?? this.pedidoFecha,
      pedidoFechaEntrega: pedidoFechaEntrega ?? this.pedidoFechaEntrega,
      pedidoAnticipo: pedidoAnticipo ?? this.pedidoAnticipo,
      pedidoTotalEstimado: pedidoTotalEstimado ?? this.pedidoTotalEstimado,
      pedidoEstado: pedidoEstado ?? this.pedidoEstado,
      pedidoNotas: pedidoNotas ?? this.pedidoNotas,
    );
  }
}