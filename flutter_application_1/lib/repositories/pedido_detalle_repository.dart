import 'package:sqflite/sqflite.dart';
import '../models/pedido_detalle.dart';

class PedidoDetalleRepository {
  static const String tableName = 'pedido_detalle';
  final Future<Database> Function() getDatabase;

  PedidoDetalleRepository({required this.getDatabase});

  Future<int> insert(PedidoDetalle detalle) async {
    final db = await getDatabase();
    return db.insert(
      tableName,
      detalle.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<void> insertAll(List<PedidoDetalle> detalles) async {
    if (detalles.isEmpty) return;
    final db = await getDatabase();
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final detalle in detalles) {
        batch.insert(
          tableName,
          detalle.toMap(),
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<PedidoDetalle>> getAll() async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      orderBy: 'pedido_det_id ASC',
    );
    return rows.map(PedidoDetalle.fromMap).toList();
  }

  Future<List<PedidoDetalle>> getByPedidoId(int pedidoId) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'pedido_det_pedido_id = ?',
      whereArgs: [pedidoId],
      orderBy: 'pedido_det_id ASC',
    );
    return rows.map(PedidoDetalle.fromMap).toList();
  }

  Future<PedidoDetalle?> getById(int id) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'pedido_det_id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PedidoDetalle.fromMap(rows.first);
  }

  Future<int> update(PedidoDetalle detalle) async {
    final id = detalle.pedidoDetId;
    if (id == null) {
      throw ArgumentError('No se puede actualizar PedidoDetalle sin pedidoDetId.');
    }
    final db = await getDatabase();
    return db.update(
      tableName,
      detalle.toMap(),
      where: 'pedido_det_id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'pedido_det_id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteByPedidoId(int pedidoId) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'pedido_det_pedido_id = ?',
      whereArgs: [pedidoId],
    );
  }
}