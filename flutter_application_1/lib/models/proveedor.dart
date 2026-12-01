class Proveedor {
  final int? id;
  final int negocioId;
  final String nombre;
  final String? contacto;
  final String? telefono;
  final String? correo;
  final String? direccion;
  final String? condicionesPago;
  final bool activo;

  const Proveedor({
    this.id,
    required this.negocioId,
    required this.nombre,
    this.contacto,
    this.telefono,
    this.correo,
    this.direccion,
    this.condicionesPago,
    this.activo = true,
  });

  factory Proveedor.fromMap(Map<String, Object?> m) => Proveedor(
        id: m['prov_id'] as int?,
        negocioId: m['prov_negocio_id'] as int,
        nombre: m['prov_nombre'] as String,
        contacto: m['prov_contacto'] as String?,
        telefono: m['prov_telefono'] as String?,
        correo: m['prov_correo'] as String?,
        direccion: m['prov_direccion'] as String?,
        condicionesPago: m['prov_condiciones_pago'] as String?,
        activo: (m['prov_activo'] as int? ?? 1) == 1,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'prov_id': id,
        'prov_negocio_id': negocioId,
        'prov_nombre': nombre,
        'prov_contacto': contacto,
        'prov_telefono': telefono,
        'prov_correo': correo,
        'prov_direccion': direccion,
        'prov_condiciones_pago': condicionesPago,
        'prov_activo': activo ? 1 : 0,
      };
}