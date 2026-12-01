class MovimientoInventario {
  // Los valores permitidos por el CHECK de tu tabla. Usarlos evita errores de dedo.
  static const entrada = 'entrada';
  static const salida = 'salida';
  static const ajuste = 'ajuste';

  final int? id;
  final int negocioId;
  final int productoId;
  final String tipo; // entrada | salida | ajuste
  final int cantidad; // entrada/salida: positiva. ajuste: con signo (+ sube, - baja)
  final String? motivo;
  final DateTime fecha;

  const MovimientoInventario({
    this.id,
    required this.negocioId,
    required this.productoId,
    required this.tipo,
    required this.cantidad,
    this.motivo,
    required this.fecha,
  });

  MovimientoInventario conId(int id) => MovimientoInventario(
        id: id,
        negocioId: negocioId,
        productoId: productoId,
        tipo: tipo,
        cantidad: cantidad,
        motivo: motivo,
        fecha: fecha,
      );

  factory MovimientoInventario.fromMap(Map<String, Object?> m) =>
      MovimientoInventario(
        id: m['inv_mov_id'] as int?,
        negocioId: m['inv_mov_negocio_id'] as int,
        productoId: m['inv_mov_producto_id'] as int,
        tipo: m['inv_mov_tipo'] as String,
        cantidad: m['inv_mov_cantidad'] as int,
        motivo: m['inv_mov_motivo'] as String?,
        fecha: DateTime.parse(m['inv_mov_fecha'] as String),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'inv_mov_id': id,
        'inv_mov_negocio_id': negocioId,
        'inv_mov_producto_id': productoId,
        'inv_mov_tipo': tipo,
        'inv_mov_cantidad': cantidad,
        'inv_mov_motivo': motivo,
        'inv_mov_fecha': fecha.toIso8601String(),
      };
}