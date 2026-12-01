import 'package:sqflite/sqflite.dart';
import '../models/venta_detalle.dart';

class VentaDetalleRepository {
  static const String tableName = 'venta_detalle';
  final Future<Database> Function() getDatabase;

  VentaDetalleRepository({required this.getDatabase});

  Future<int> insert(VentaDetalle detalle) async {
    final db = await getDatabase();
    return db.insert(tableName, detalle.toMap());
  }

  Future<List<VentaDetalle>> getByVentaId(int ventaId) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'venta_det_venta_id = ?',
      whereArgs: [ventaId],
      orderBy: 'venta_det_id ASC',
    );
    return rows.map(VentaDetalle.fromMap).toList();
  }

  Future<VentaDetalle?> getById(int id) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'venta_det_id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return VentaDetalle.fromMap(rows.first);
  }

  Future<int> update(VentaDetalle detalle) async {
    final db = await getDatabase();
    return db.update(
      tableName,
      detalle.toMap(),
      where: 'venta_det_id = ?',
      whereArgs: [detalle.ventaDetId],
    );
  }

  Future<int> delete(int id) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'venta_det_id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteByVentaId(int ventaId) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'venta_det_venta_id = ?',
      whereArgs: [ventaId],
    );
  }
}