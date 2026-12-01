import 'package:sqflite/sqflite.dart';
import '../models/pago_credito.dart';

class PagoCreditoRepository {
  static const String tableName = 'pagos_credito';
  final Future<Database> Function() getDatabase;

  PagoCreditoRepository({required this.getDatabase});

  Future<int> insert(PagoCredito pago) async {
    final db = await getDatabase();
    return db.transaction((txn) async {
      final pagoId = await txn.insert(tableName, pago.toMap());

      final credRows = await txn.query(
        'creditos',
        where: 'cred_id = ?',
        whereArgs: [pago.pagoCredCreditoId],
        limit: 1,
      );

      if (credRows.isNotEmpty) {
        final montoTotal =
            (credRows.first['cred_monto_total'] as num?)?.toDouble() ?? 0.0;
        final abonadoRows = await txn.rawQuery(
          '''
          SELECT COALESCE(SUM(pago_cred_monto), 0) AS total_abonado
          FROM pagos_credito
          WHERE pago_cred_credito_id = ?
          ''',
          [pago.pagoCredCreditoId],
        );
        final totalAbonado =
            (abonadoRows.first['total_abonado'] as num?)?.toDouble() ?? 0.0;

        if (totalAbonado >= montoTotal) {
          await txn.update(
            'creditos',
            {'cred_estado': 'pagado'},
            where: 'cred_id = ?',
            whereArgs: [pago.pagoCredCreditoId],
          );
        }
      }

      return pagoId;
    });
  }

  Future<List<PagoCredito>> getByCreditoId(int creditoId) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'pago_cred_credito_id = ?',
      whereArgs: [creditoId],
      orderBy: 'pago_cred_fecha DESC, pago_cred_id DESC',
    );
    return rows.map(PagoCredito.fromMap).toList();
  }

  Future<double> getTotalAbonadoByCreditoId(int creditoId) async {
    final db = await getDatabase();
    final rows = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(pago_cred_monto), 0) AS total_abonado
      FROM pagos_credito
      WHERE pago_cred_credito_id = ?
      ''',
      [creditoId],
    );
    if (rows.isEmpty) return 0.0;
    return (rows.first['total_abonado'] as num?)?.toDouble() ?? 0.0;
  }

  Future<PagoCredito?> getById(int id) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'pago_cred_id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PagoCredito.fromMap(rows.first);
  }

  Future<int> update(PagoCredito pago) async {
    final db = await getDatabase();
    return db.update(
      tableName,
      pago.toMap(),
      where: 'pago_cred_id = ?',
      whereArgs: [pago.pagoCredId],
    );
  }

  Future<int> delete(int id) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'pago_cred_id = ?',
      whereArgs: [id],
    );
  }
}