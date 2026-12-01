import 'package:sqflite/sqflite.dart';
import '../models/venta.dart';
import '../models/venta_detalle.dart';

class VentaRepository {
  final Future<Database> Function() getDatabase;

  const VentaRepository({required this.getDatabase});

  static const String tableName = 'ventas';
  static const String detalleTableName = 'venta_detalle';

  Future<List<Venta>> getVentas() async {
    final db = await getDatabase();
    final rows = await db.query(tableName, orderBy: 'venta_id DESC');
    return rows.map(Venta.fromMap).toList();
  }

  Future<Venta?> getVentaById(int id) async {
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

  Future<int> insertVenta(Venta venta) async {
    final db = await getDatabase();
    return db.insert(
      tableName,
      venta.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateVenta(Venta venta) async {
    final db = await getDatabase();
    return db.update(
      tableName,
      venta.toMap(),
      where: 'venta_id = ?',
      whereArgs: [venta.ventaId],
    );
  }

  Future<int> deleteVenta(int id) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'venta_id = ?',
      whereArgs: [id],
    );
  }

  Future<int> insertVentaConDetalles(
    Venta venta,
    List<VentaDetalle> detalles,
  ) async {
    final db = await getDatabase();
    return db.transaction<int>((txn) async {
      final ventaId = await txn.insert(
        tableName,
        venta.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      for (final d in detalles) {
        await txn.insert(
          detalleTableName,
          d.copyWith(detalleVentaId: ventaId).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      return ventaId;
    });
  }
}