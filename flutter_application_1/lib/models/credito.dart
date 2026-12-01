class Credito {
  final int? credId;
  final int credVentaId;
  final int credClienteId;
  final double credMontoTotal;
  final String credPlazo; // '15_dias' | '1_mes'
  final String credFechaInicio;
  final String credFechaVencimiento;
  final String credEstado; // 'vigente' | 'vencido' | 'pagado'

  const Credito({
    this.credId,
    required this.credVentaId,
    required this.credClienteId,
    required this.credMontoTotal,
    required this.credPlazo,
    required this.credFechaInicio,
    required this.credFechaVencimiento,
    this.credEstado = 'vigente',
  });

  String get folio => credId != null
      ? '#${credId.toString().padLeft(4, '0')}'
      : 'V-$credVentaId';

  String get plazoDias => credPlazo == '1_mes' ? '30' : '15';

  factory Credito.fromMap(Map<String, dynamic> map) {
    return Credito(
      credId: map['cred_id'] as int?,
      credVentaId: map['cred_venta_id'] as int,
      credClienteId: map['cred_cliente_id'] as int,
      credMontoTotal: (map['cred_monto_total'] as num?)?.toDouble() ?? 0.0,
      credPlazo: map['cred_plazo'] as String? ?? '15_dias',
      credFechaInicio: map['cred_fecha_inicio'] as String? ?? '',
      credFechaVencimiento: map['cred_fecha_vencimiento'] as String? ?? '',
      credEstado: map['cred_estado'] as String? ?? 'vigente',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (credId != null) 'cred_id': credId,
      'cred_venta_id': credVentaId,
      'cred_cliente_id': credClienteId,
      'cred_monto_total': credMontoTotal,
      'cred_plazo': credPlazo,
      'cred_fecha_inicio': credFechaInicio,
      'cred_fecha_vencimiento': credFechaVencimiento,
      'cred_estado': credEstado,
    };
  }

  Credito copyWith({
    int? credId,
    int? credVentaId,
    int? credClienteId,
    double? credMontoTotal,
    String? credPlazo,
    String? credFechaInicio,
    String? credFechaVencimiento,
    String? credEstado,
  }) {
    return Credito(
      credId: credId ?? this.credId,
      credVentaId: credVentaId ?? this.credVentaId,
      credClienteId: credClienteId ?? this.credClienteId,
      credMontoTotal: credMontoTotal ?? this.credMontoTotal,
      credPlazo: credPlazo ?? this.credPlazo,
      credFechaInicio: credFechaInicio ?? this.credFechaInicio,
      credFechaVencimiento: credFechaVencimiento ?? this.credFechaVencimiento,
      credEstado: credEstado ?? this.credEstado,
    );
  }
}