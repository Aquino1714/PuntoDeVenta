import 'package:sqflite/sqflite.dart';
import '../models/venta.dart';
import '../models/venta_detalle.dart';

class VentaRepository {
  static const String tableName = 'ventas';
  final Future<Database> Function() getDatabase;

  VentaRepository({required this.getDatabase});

  Future<int> insert(Venta venta) async {
    final db = await getDatabase();
    return db.insert(tableName, venta.toMap());
  }

  Future<int> registrarVentaConDetalles({
    required Venta venta,
    required List<VentaDetalle> detalles,
  }) async {
    final db = await getDatabase();
    return db.transaction((txn) async {
      final ventaId = await txn.insert(tableName, venta.toMap());

      for (final det in detalles) {
        await txn.insert(
          'venta_detalle',
          det.copyWith(ventaDetVentaId: ventaId).toMap(),
        );

        if (det.ventaDetVarianteId != null) {
          await txn.rawUpdate(
            '''
            UPDATE variantes
            SET var_unidades = CASE
              WHEN var_unidades - ? < 0 THEN 0
              ELSE var_unidades - ?
            END
            WHERE var_id = ?
            ''',
            [det.ventaDetCantidad, det.ventaDetCantidad, det.ventaDetVarianteId],
          );
        }

        await txn.rawUpdate(
          '''
          UPDATE productos
          SET prod_unidades = CASE
            WHEN prod_unidades - ? < 0 THEN 0
            ELSE prod_unidades - ?
          END
          WHERE prod_id = ?
          ''',
          [det.ventaDetCantidad, det.ventaDetCantidad, det.ventaDetProductoId],
        );
      }

      return ventaId;
    });
  }

  Future<List<Venta>> getAll({int? negocioId}) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: negocioId != null ? 'venta_negocio_id = ?' : null,
      whereArgs: negocioId != null ? [negocioId] : null,
      orderBy: 'venta_id DESC',
    );
    return rows.map(Venta.fromMap).toList();
  }

  Future<Venta?> getById(int id) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'venta_id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Venta.fromMap(rows.first);
  }

  Future<List<Venta>> getByClienteId(int clienteId) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'venta_cliente_id = ?',
      whereArgs: [clienteId],
      orderBy: 'venta_id DESC',
    );
    return rows.map(Venta.fromMap).toList();
  }

  Future<List<Venta>> getByRangoFechas({
    required String fechaInicio,
    required String fechaFin,
    int? negocioId,
  }) async {
    final db = await getDatabase();
    final whereClauses = <String>['venta_fecha >= ?', 'venta_fecha <= ?'];
    final whereArgs = <Object?>[fechaInicio, fechaFin];

    if (negocioId != null) {
      whereClauses.add('venta_negocio_id = ?');
      whereArgs.add(negocioId);
    }

    final rows = await db.query(
      tableName,
      where: whereClauses.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'venta_fecha DESC, venta_id DESC',
    );
    return rows.map(Venta.fromMap).toList();
  }

  Future<int> update(Venta venta) async {
    final db = await getDatabase();
    return db.update(
      tableName,
      venta.toMap(),
      where: 'venta_id = ?',
      whereArgs: [venta.ventaId],
    );
  }

  Future<int> delete(int id) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'venta_id = ?',
      whereArgs: [id],
    );
  }
}