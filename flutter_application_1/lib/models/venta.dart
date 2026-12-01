class Venta {
  final int? ventaId;
  final int? ventaClienteId;
  final int? ventaNegocioId;
  final String ventaFecha;
  final String ventaTipoPago;
  final double ventaTotal;
  final double ventaDescuento;
  final String? ventaTitulo;
  final String? clienteNombre;

  const Venta({
    this.ventaId,
    this.ventaClienteId,
    this.ventaNegocioId,
    required this.ventaFecha,
    this.ventaTipoPago = 'Contado',
    this.ventaTotal = 0.0,
    this.ventaDescuento = 0.0,
    this.ventaTitulo,
    this.clienteNombre,
  });

  factory Venta.fromMap(Map<String, dynamic> map) {
    return Venta(
      ventaId: map['venta_id'] as int?,
      ventaClienteId: map['venta_cliente_id'] as int?,
      ventaNegocioId: map['venta_negocio_id'] as int?,
      ventaFecha: map['venta_fecha'] as String? ?? '',
      ventaTipoPago: map['venta_tipo_pago'] as String? ?? 'Contado',
      ventaTotal: (map['venta_total'] as num?)?.toDouble() ?? 0.0,
      ventaDescuento: (map['venta_descuento'] as num?)?.toDouble() ?? 0.0,
      ventaTitulo: map['venta_titulo'] as String?,
      clienteNombre: map['cliente_nombre'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (ventaId != null) 'venta_id': ventaId,
      if (ventaClienteId != null) 'venta_cliente_id': ventaClienteId,
      if (ventaNegocioId != null) 'venta_negocio_id': ventaNegocioId,
      'venta_fecha': ventaFecha,
      'venta_tipo_pago': ventaTipoPago,
      'venta_total': ventaTotal,
      if (ventaDescuento > 0) 'venta_descuento': ventaDescuento,
      if (ventaTitulo != null) 'venta_titulo': ventaTitulo,
    };
  }

  Venta copyWith({
    int? ventaId,
    int? ventaClienteId,
    int? ventaNegocioId,
    String? ventaFecha,
    String? ventaTipoPago,
    double? ventaTotal,
    double? ventaDescuento,
    String? ventaTitulo,
    String? clienteNombre,
  }) {
    return Venta(
      ventaId: ventaId ?? this.ventaId,
      ventaClienteId: ventaClienteId ?? this.ventaClienteId,
      ventaNegocioId: ventaNegocioId ?? this.ventaNegocioId,
      ventaFecha: ventaFecha ?? this.ventaFecha,
      ventaTipoPago: ventaTipoPago ?? this.ventaTipoPago,
      ventaTotal: ventaTotal ?? this.ventaTotal,
      ventaDescuento: ventaDescuento ?? this.ventaDescuento,
      ventaTitulo: ventaTitulo ?? this.ventaTitulo,
      clienteNombre: clienteNombre ?? this.clienteNombre,
    );
  }
}