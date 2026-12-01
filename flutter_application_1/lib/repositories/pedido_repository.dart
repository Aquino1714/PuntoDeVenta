import 'package:sqflite/sqflite.dart';
import '../models/pedido.dart';
import '../models/pedido_detalle.dart';

class PedidoRepository {
  static const String tableName = 'pedidos';
  final Future<Database> Function() getDatabase;

  PedidoRepository({required this.getDatabase});

  Future<int> insert(Pedido pedido) async {
    final db = await getDatabase();
    return db.insert(tableName, pedido.toMap());
  }

  Future<int> registrarPedidoConDetalles({
    required Pedido pedido,
    required List<PedidoDetalle> detalles,
  }) async {
    final db = await getDatabase();
    return db.transaction((txn) async {
      final pedidoId = await txn.insert(tableName, pedido.toMap());
      for (final det in detalles) {
        await txn.insert(
          'pedido_detalle',
          det.copyWith(pedidoDetPedidoId: pedidoId).toMap(),
        );
      }
      return pedidoId;
    });
  }

  Future<List<Pedido>> getAll({int? negocioId, String? estado}) async {
    final db = await getDatabase();
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (negocioId != null) {
      whereClauses.add('pedido_negocio_id = ?');
      whereArgs.add(negocioId);
    }
    if (estado != null) {
      whereClauses.add('pedido_estado = ?');
      whereArgs.add(estado);
    }

    final rows = await db.query(
      tableName,
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'pedido_id DESC',
    );
    return rows.map(Pedido.fromMap).toList();
  }

  Future<Pedido?> getById(int id) async {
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

  Future<List<Pedido>> getByClienteId(int clienteId) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'pedido_cliente_id = ?',
      whereArgs: [clienteId],
      orderBy: 'pedido_id DESC',
    );
    return rows.map(Pedido.fromMap).toList();
  }

  Future<int> update(Pedido pedido) async {
    final db = await getDatabase();
    return db.update(
      tableName,
      pedido.toMap(),
      where: 'pedido_id = ?',
      whereArgs: [pedido.pedidoId],
    );
  }

  Future<int> actualizarEstado(int id, String estado) async {
    final db = await getDatabase();
    return db.update(
      tableName,
      {'pedido_estado': estado},
      where: 'pedido_id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'pedido_id = ?',
      whereArgs: [id],
    );
  }
}