class PagoCredito {
  final int? pagoCredId;
  final int pagoCredCreditoId;
  final double pagoCredMonto;
  final String pagoCredMetodoPago;
  final String? pagoCredReferencia;
  final String pagoCredFecha;

  const PagoCredito({
    this.pagoCredId,
    required this.pagoCredCreditoId,
    required this.pagoCredMonto,
    required this.pagoCredMetodoPago,
    this.pagoCredReferencia,
    required this.pagoCredFecha,
  });

  factory PagoCredito.fromMap(Map<String, dynamic> map) {
    return PagoCredito(
      pagoCredId: map['pago_cred_id'] as int?,
      pagoCredCreditoId: map['pago_cred_credito_id'] as int,
      pagoCredMonto: (map['pago_cred_monto'] as num?)?.toDouble() ?? 0.0,
      pagoCredMetodoPago: map['pago_cred_metodo_pago'] as String? ?? '',
      pagoCredReferencia: map['pago_cred_referencia'] as String?,
      pagoCredFecha: map['pago_cred_fecha'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (pagoCredId != null) 'pago_cred_id': pagoCredId,
      'pago_cred_credito_id': pagoCredCreditoId,
      'pago_cred_monto': pagoCredMonto,
      'pago_cred_metodo_pago': pagoCredMetodoPago,
      'pago_cred_referencia': pagoCredReferencia,
      'pago_cred_fecha': pagoCredFecha,
    };
  }

  PagoCredito copyWith({
    int? pagoCredId,
    int? pagoCredCreditoId,
    double? pagoCredMonto,
    String? pagoCredMetodoPago,
    String? pagoCredReferencia,
    String? pagoCredFecha,
  }) {
    return PagoCredito(
      pagoCredId: pagoCredId ?? this.pagoCredId,
      pagoCredCreditoId: pagoCredCreditoId ?? this.pagoCredCreditoId,
      pagoCredMonto: pagoCredMonto ?? this.pagoCredMonto,
      pagoCredMetodoPago: pagoCredMetodoPago ?? this.pagoCredMetodoPago,
      pagoCredReferencia: pagoCredReferencia ?? this.pagoCredReferencia,
      pagoCredFecha: pagoCredFecha ?? this.pagoCredFecha,
    );
  }
}