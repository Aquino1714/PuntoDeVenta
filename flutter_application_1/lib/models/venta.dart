class Venta {
  final int? ventaId;
  final int ventaNegocioId;
  final int? ventaClienteId;
  final String ventaFecha;
  final double ventaTotal;
  final double ventaDescuento;
  final String ventaMetodoPago;
  final double ventaMontoPagado;

  const Venta({
    this.ventaId,
    required this.ventaNegocioId,
    this.ventaClienteId,
    required this.ventaFecha,
    this.ventaTotal = 0.0,
    this.ventaDescuento = 0.0,
    required this.ventaMetodoPago,
    this.ventaMontoPagado = 0.0,
  });

  double get saldoPendiente {
    final diff = ventaTotal - ventaMontoPagado;
    return diff > 0 ? diff : 0.0;
  }

  factory Venta.fromMap(Map<String, dynamic> map) {
    return Venta(
      ventaId: map['venta_id'] as int?,
      ventaNegocioId: map['venta_negocio_id'] as int,
      ventaClienteId: map['venta_cliente_id'] as int?,
      ventaFecha: map['venta_fecha'] as String? ?? '',
      ventaTotal: (map['venta_total'] as num?)?.toDouble() ?? 0.0,
      ventaDescuento: (map['venta_descuento'] as num?)?.toDouble() ?? 0.0,
      ventaMetodoPago: map['venta_metodo_pago'] as String? ?? '',
      ventaMontoPagado: (map['venta_monto_pagado'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (ventaId != null) 'venta_id': ventaId,
      'venta_negocio_id': ventaNegocioId,
      'venta_cliente_id': ventaClienteId,
      'venta_fecha': ventaFecha,
      'venta_total': ventaTotal,
      'venta_descuento': ventaDescuento,
      'venta_metodo_pago': ventaMetodoPago,
      'venta_monto_pagado': ventaMontoPagado,
    };
  }

  Venta copyWith({
    int? ventaId,
    int? ventaNegocioId,
    int? ventaClienteId,
    String? ventaFecha,
    double? ventaTotal,
    double? ventaDescuento,
    String? ventaMetodoPago,
    double? ventaMontoPagado,
  }) {
    return Venta(
      ventaId: ventaId ?? this.ventaId,
      ventaNegocioId: ventaNegocioId ?? this.ventaNegocioId,
      ventaClienteId: ventaClienteId ?? this.ventaClienteId,
      ventaFecha: ventaFecha ?? this.ventaFecha,
      ventaTotal: ventaTotal ?? this.ventaTotal,
      ventaDescuento: ventaDescuento ?? this.ventaDescuento,
      ventaMetodoPago: ventaMetodoPago ?? this.ventaMetodoPago,
      ventaMontoPagado: ventaMontoPagado ?? this.ventaMontoPagado,
    );
  }
}
