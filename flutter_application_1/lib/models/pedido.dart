class Pedido {
  final int? pedidoId;
  final int? pedidoClienteId;
  final int? pedidoNegocioId;
  final String pedidoFecha;
  final String pedidoEstado;
  final double pedidoTotal;

  const Pedido({
    this.pedidoId,
    this.pedidoClienteId,
    this.pedidoNegocioId,
    required this.pedidoFecha,
    this.pedidoEstado = 'pendiente',
    this.pedidoTotal = 0.0,
  });

  factory Pedido.fromMap(Map<String, dynamic> map) {
    return Pedido(
      pedidoId: map['pedido_id'] as int?,
      pedidoClienteId: map['pedido_cliente_id'] as int?,
      pedidoNegocioId: map['pedido_negocio_id'] as int?,
      pedidoFecha: map['pedido_fecha'] as String? ?? '',
      pedidoEstado: map['pedido_estado'] as String? ?? 'pendiente',
      pedidoTotal: (map['pedido_total'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (pedidoId != null) 'pedido_id': pedidoId,
      if (pedidoClienteId != null) 'pedido_cliente_id': pedidoClienteId,
      if (pedidoNegocioId != null) 'pedido_negocio_id': pedidoNegocioId,
      'pedido_fecha': pedidoFecha,
      'pedido_estado': pedidoEstado,
      'pedido_total': pedidoTotal,
    };
  }

  Pedido copyWith({
    int? pedidoId,
    int? pedidoClienteId,
    int? pedidoNegocioId,
    String? pedidoFecha,
    String? pedidoEstado,
    double? pedidoTotal,
  }) {
    return Pedido(
      pedidoId: pedidoId ?? this.pedidoId,
      pedidoClienteId: pedidoClienteId ?? this.pedidoClienteId,
      pedidoNegocioId: pedidoNegocioId ?? this.pedidoNegocioId,
      pedidoFecha: pedidoFecha ?? this.pedidoFecha,
      pedidoEstado: pedidoEstado ?? this.pedidoEstado,
      pedidoTotal: pedidoTotal ?? this.pedidoTotal,
    );
  }
}