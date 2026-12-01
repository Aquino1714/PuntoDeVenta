import 'package:sqflite/sqflite.dart';
import '../models/pedido.dart';

class PedidoRepository {
  final Future<Database> Function() getDatabase;

  const PedidoRepository({required this.getDatabase});

  static const String tableName = 'pedidos';

  Future<List<Pedido>> getPedidos({int? clienteId, int? negocioId}) async {
    final db = await getDatabase();
    final whereParts = <String>[];
    final whereArgs = <Object?>[];

    if (clienteId != null) {
      whereParts.add('pedido_cliente_id = ?');
      whereArgs.add(clienteId);
    }
    if (negocioId != null) {
      whereParts.add('pedido_negocio_id = ?');
      whereArgs.add(negocioId);
    }

    final rows = await db.query(
      tableName,
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'pedido_id DESC',
    );
    return rows.map(Pedido.fromMap).toList();
  }

  Future<Pedido?> getPedidoById(int id) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'pedido_id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Pedido.fromMap(rows.first);
  }

  Future<int> insertPedido(Pedido pedido) async {
    final db = await getDatabase();
    return db.insert(
      tableName,
      pedido.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updatePedido(Pedido pedido) async {
    final db = await getDatabase();
    return db.update(
      tableName,
      pedido.toMap(),
      where: 'pedido_id = ?',
      whereArgs: [pedido.pedidoId],
    );
  }

  Future<int> deletePedido(int id) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'pedido_id = ?',
      whereArgs: [id],
    );
  }
}