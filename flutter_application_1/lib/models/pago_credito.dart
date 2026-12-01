import 'cliente.dart';

class PagoCredito {
  final int? pagoId;
  final int pagoCredId;
  final double pagoMonto;
  final String pagoFecha;
  final String? pagoMetodo;

  const PagoCredito({
    this.pagoId,
    required this.pagoCredId,
    required this.pagoMonto,
    required this.pagoFecha,
    this.pagoMetodo,
  });

  factory PagoCredito.fromMap(Map<String, dynamic> map) {
    return PagoCredito(
      pagoId: map['pago_id'] as int?,
      pagoCredId: (map['pago_cred_id'] ?? map['cred_id']) as int,
      pagoMonto: (map['pago_monto'] as num?)?.toDouble() ?? 0.0,
      pagoFecha: map['pago_fecha'] as String? ?? '',
      pagoMetodo: map['pago_metodo'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (pagoId != null) 'pago_id': pagoId,
      'pago_cred_id': pagoCredId,
      'pago_monto': pagoMonto,
      'pago_fecha': pagoFecha,
      if (pagoMetodo != null) 'pago_metodo': pagoMetodo,
    };
  }

  PagoCredito copyWith({
    int? pagoId,
    int? pagoCredId,
    double? pagoMonto,
    String? pagoFecha,
    String? pagoMetodo,
  }) {
    return PagoCredito(
      pagoId: pagoId ?? this.pagoId,
      pagoCredId: pagoCredId ?? this.pagoCredId,
      pagoMonto: pagoMonto ?? this.pagoMonto,
      pagoFecha: pagoFecha ?? this.pagoFecha,
      pagoMetodo: pagoMetodo ?? this.pagoMetodo,
    );
  }

  AbonoCliente toAbonoCliente({String? titulo}) {
    return AbonoCliente(
      fecha: pagoFecha,
      titulo: titulo ?? 'Abono crédito #${pagoCredId.toString().padLeft(4, '0')}',
      monto: pagoMonto,
    );
  }
}