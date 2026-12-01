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
  });

  String get nombreCompleto {
    final partes = [
      clienteNombre,
      clienteApellidoPaterno,
      clienteApellidoMaterno,
    ].where((e) => e != null && e.trim().isNotEmpty).cast<String>();
    return partes.join(' ');
  }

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
    );
  }
}