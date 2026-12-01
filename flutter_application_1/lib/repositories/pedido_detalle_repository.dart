import 'package:sqflite/sqflite.dart';
import '../models/pedido_detalle.dart';

class PedidoDetalleRepository {
  final Future<Database> Function() getDatabase;

  const PedidoDetalleRepository({required this.getDatabase});

  static const String tableName = 'pedido_detalle';

  Future<List<PedidoDetalle>> getDetallesByPedido(int pedidoId) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'detalle_pedido_id = ?',
      whereArgs: [pedidoId],
      orderBy: 'detalle_id ASC',
    );
    return rows.map(PedidoDetalle.fromMap).toList();
  }

  Future<int> insertDetalle(PedidoDetalle detalle) async {
    final db = await getDatabase();
    return db.insert(
      tableName,
      detalle.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertDetallesBatch(List<PedidoDetalle> detalles) async {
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

  Future<int> deleteDetallesByPedido(int pedidoId) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'detalle_pedido_id = ?',
      whereArgs: [pedidoId],
    );
  }
}