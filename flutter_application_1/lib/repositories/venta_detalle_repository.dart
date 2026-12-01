import 'package:sqflite/sqflite.dart';
import '../models/venta_detalle.dart';

class VentaDetalleRepository {
  final Future<Database> Function() getDatabase;

  const VentaDetalleRepository({required this.getDatabase});

  static const String tableName = 'venta_detalle';

  Future<List<VentaDetalle>> getDetallesByVenta(int ventaId) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'detalle_venta_id = ?',
      whereArgs: [ventaId],
      orderBy: 'detalle_id ASC',
    );
    return rows.map(VentaDetalle.fromMap).toList();
  }

  Future<int> insertDetalle(VentaDetalle detalle) async {
    final db = await getDatabase();
    return db.insert(
      tableName,
      detalle.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertDetallesBatch(List<VentaDetalle> detalles) async {
    final db = await getDatabase();
    final batch = db.batch();
    for (final d in detalles) {
      batch.insert(
        tableName,
        d.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<int> deleteDetallesByVenta(int ventaId) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'detalle_venta_id = ?',
      whereArgs: [ventaId],
    );
  }
}