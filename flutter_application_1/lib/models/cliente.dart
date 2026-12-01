class AbonoCliente {
  final String fecha;
  final String titulo;
  final double monto;

  const AbonoCliente({
    required this.fecha,
    required this.titulo,
    required this.monto,
  });
}

class Cliente {
  final int? clienteId;
  final int clienteNegocioId;
  final String clienteNombre;
  final String? clienteApellidoPaterno;
  final String? clienteApellidoMaterno;
  final String? clienteTelefono;
  final String? clienteCorreo;
  final String? clienteDireccion;
  final String? clienteTipoPagoHabitual;
  final bool clienteActivo;

  // Campos enriquecidos desde crédito, pagos y ventas para las screens/fichas
  final double saldoPendiente;
  final double limiteCredito;
  final String folioCredito;
  final String plazoDias;
  final List<AbonoCliente> abonos;
  final List<List<String>> compras;

  const Cliente({
    this.clienteId,
    required this.clienteNegocioId,
    required this.clienteNombre,
    this.clienteApellidoPaterno,
    this.clienteApellidoMaterno,
    this.clienteTelefono,
    this.clienteCorreo,
    this.clienteDireccion,
    this.clienteTipoPagoHabitual,
    this.clienteActivo = true,
    this.saldoPendiente = 0.0,
    this.limiteCredito = 0.0,
    this.folioCredito = '',
    this.plazoDias = '15',
    this.abonos = const [],
    this.compras = const [],
  });

  String get nombreCompleto {
    final partes = [
      clienteNombre,
      clienteApellidoPaterno,
      clienteApellidoMaterno,
    ].where((e) => e != null && e.trim().isNotEmpty).cast<String>();
    return partes.join(' ');
  }

  // Getters de compatibilidad para las screens existentes
  int get id => clienteId ?? 0;
  String get fullName => nombreCompleto;
  String get telefono => clienteTelefono ?? '';
  String get correo => clienteCorreo ?? '';
  String get direccion => clienteDireccion ?? '';
  String get tipoPago => clienteTipoPagoHabitual ?? 'Contado';
  double get saldo => saldoPendiente;
  double get limite => limiteCredito;
  bool get tieneSaldo => saldoPendiente > 0;
  String get folio => folioCredito;
  String get plazo => plazoDias;

  factory Cliente.fromMap(Map<String, dynamic> map) {
    return Cliente(
      clienteId: map['cliente_id'] as int?,
      clienteNegocioId: map['cliente_negocio_id'] as int,
      clienteNombre: map['cliente_nombre'] as String? ?? '',
      clienteApellidoPaterno: map['cliente_apellido_paterno'] as String?,
      clienteApellidoMaterno: map['cliente_apellido_materno'] as String?,
      clienteTelefono: map['cliente_telefono'] as String?,
      clienteCorreo: map['cliente_correo'] as String?,
      clienteDireccion: map['cliente_direccion'] as String?,
      clienteTipoPagoHabitual: map['cliente_tipo_pago_habitual'] as String?,
      clienteActivo: (map['cliente_activo'] as int? ?? 1) == 1,
      saldoPendiente: (map['saldo_pendiente'] as num?)?.toDouble() ?? 0.0,
      limiteCredito: (map['limite_credito'] as num?)?.toDouble() ?? 0.0,
      folioCredito: map['folio_credito'] as String? ?? '',
      plazoDias: map['plazo_dias'] as String? ?? '15',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (clienteId != null) 'cliente_id': clienteId,
      'cliente_negocio_id': clienteNegocioId,
      'cliente_nombre': clienteNombre,
      'cliente_apellido_paterno': clienteApellidoPaterno,
      'cliente_apellido_materno': clienteApellidoMaterno,
      'cliente_telefono': clienteTelefono,
      'cliente_correo': clienteCorreo,
      'cliente_direccion': clienteDireccion,
      'cliente_tipo_pago_habitual': clienteTipoPagoHabitual,
      'cliente_activo': clienteActivo ? 1 : 0,
    };
  }

  Cliente copyWith({
    int? clienteId,
    int? clienteNegocioId,
    String? clienteNombre,
    String? clienteApellidoPaterno,
    String? clienteApellidoMaterno,
    String? clienteTelefono,
    String? clienteCorreo,
    String? clienteDireccion,
    String? clienteTipoPagoHabitual,
    bool? clienteActivo,
    double? saldoPendiente,
    double? limiteCredito,
    String? folioCredito,
    String? plazoDias,
    List<AbonoCliente>? abonos,
    List<List<String>>? compras,
  }) {
    return Cliente(
      clienteId: clienteId ?? this.clienteId,
      clienteNegocioId: clienteNegocioId ?? this.clienteNegocioId,
      clienteNombre: clienteNombre ?? this.clienteNombre,
      clienteApellidoPaterno:
          clienteApellidoPaterno ?? this.clienteApellidoPaterno,
      clienteApellidoMaterno:
          clienteApellidoMaterno ?? this.clienteApellidoMaterno,
      clienteTelefono: clienteTelefono ?? this.clienteTelefono,
      clienteCorreo: clienteCorreo ?? this.clienteCorreo,
      clienteDireccion: clienteDireccion ?? this.clienteDireccion,
      clienteTipoPagoHabitual:
          clienteTipoPagoHabitual ?? this.clienteTipoPagoHabitual,
      clienteActivo: clienteActivo ?? this.clienteActivo,
      saldoPendiente: saldoPendiente ?? this.saldoPendiente,
      limiteCredito: limiteCredito ?? this.limiteCredito,
      folioCredito: folioCredito ?? this.folioCredito,
      plazoDias: plazoDias ?? this.plazoDias,
      abonos: abonos ?? this.abonos,
      compras: compras ?? this.compras,
    );
  }
}