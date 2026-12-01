import 'package:sqflite/sqflite.dart';
import '../models/credito.dart';

class CreditoRepository {
  static const String tableName = 'creditos';
  final Future<Database> Function() getDatabase;

  CreditoRepository({required this.getDatabase});

  Future<int> insert(Credito credito) async {
    final db = await getDatabase();
    return db.insert(tableName, credito.toMap());
  }

  Future<List<Credito>> getAll({String? estado}) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: estado != null ? 'cred_estado = ?' : null,
      whereArgs: estado != null ? [estado] : null,
      orderBy: 'cred_id DESC',
    );
    return rows.map(Credito.fromMap).toList();
  }

  Future<Credito?> getById(int id) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'cred_id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Credito.fromMap(rows.first);
  }

  Future<List<Credito>> getByClienteId(int clienteId) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'cred_cliente_id = ?',
      whereArgs: [clienteId],
      orderBy: 'cred_id DESC',
    );
    return rows.map(Credito.fromMap).toList();
  }

  Future<Credito?> getByVentaId(int ventaId) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'cred_venta_id = ?',
      whereArgs: [ventaId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Credito.fromMap(rows.first);
  }

  Future<double> getTotalCuentasPorCobrar({int? clienteId}) async {
    final db = await getDatabase();
    final rows = await db.rawQuery(
      '''
      SELECT COALESCE(
        SUM(
          c.cred_monto_total - COALESCE((
            SELECT SUM(p.pago_cred_monto)
            FROM pagos_credito p
            WHERE p.pago_cred_credito_id = c.cred_id
          ), 0)
        ), 0
      ) AS saldo_pendiente
      FROM creditos c
      WHERE c.cred_estado != 'pagado'
      ${clienteId != null ? 'AND c.cred_cliente_id = ?' : ''}
      ''',
      clienteId != null ? [clienteId] : null,
    );
    if (rows.isEmpty) return 0.0;
    return (rows.first['saldo_pendiente'] as num?)?.toDouble() ?? 0.0;
  }

  Future<int> update(Credito credito) async {
    final db = await getDatabase();
    return db.update(
      tableName,
      credito.toMap(),
      where: 'cred_id = ?',
      whereArgs: [credito.credId],
    );
  }

  Future<int> actualizarEstado(int id, String estado) async {
    final db = await getDatabase();
    return db.update(
      tableName,
      {'cred_estado': estado},
      where: 'cred_id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'cred_id = ?',
      whereArgs: [id],
    );
  }
}