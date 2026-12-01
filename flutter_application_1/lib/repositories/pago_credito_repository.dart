import 'package:sqflite/sqflite.dart';
import '../models/cliente.dart';
import '../models/pago_credito.dart';

class PagoCreditoRepository {
  final Future<Database> Function() getDatabase;

  const PagoCreditoRepository({required this.getDatabase});

  static const String tableName = 'pagos_credito';

  Future<List<PagoCredito>> getPagosByCredito(int credId) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'pago_cred_id = ?',
      whereArgs: [credId],
      orderBy: 'pago_id DESC',
    );
    return rows.map(PagoCredito.fromMap).toList();
  }

  Future<List<AbonoCliente>> getAbonosCliente(int clienteId) async {
    final db = await getDatabase();
    final creditosRows = await db.query(
      'creditos',
      where: 'cred_cliente_id = ?',
      whereArgs: [clienteId],
    );
    final credIds = creditosRows
        .map((r) => r['cred_id'] as int?)
        .whereType<int>()
        .toSet();
    if (credIds.isEmpty) return const [];

    final pagosRows = await db.query(tableName, orderBy: 'pago_id DESC');
    return pagosRows
        .map(PagoCredito.fromMap)
        .where((p) => credIds.contains(p.pagoCredId))
        .map((p) => p.toAbonoCliente())
        .toList();
  }

  Future<double> getTotalAbonado(int credId) async {
    final pagos = await getPagosByCredito(credId);
    return pagos.fold<double>(0.0, (sum, p) => sum + p.pagoMonto);
  }

  Future<int> insertPago(PagoCredito pago) async {
    final db = await getDatabase();
    return db.insert(
      tableName,
      pago.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> deletePago(int pagoId) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'pago_id = ?',
      whereArgs: [pagoId],
    );
  }
}