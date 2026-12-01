import 'package:sqflite/sqflite.dart';
import '../models/credito.dart';

class CreditoRepository {
  final Future<Database> Function() getDatabase;

  const CreditoRepository({required this.getDatabase});

  static const String tableName = 'creditos';

  Future<List<Credito>> getCreditos({int? clienteId, String? estado}) async {
    final db = await getDatabase();
    final whereParts = <String>[];
    final whereArgs = <Object?>[];

    if (clienteId != null) {
      whereParts.add('cred_cliente_id = ?');
      whereArgs.add(clienteId);
    }
    if (estado != null && estado.isNotEmpty) {
      whereParts.add('cred_estado = ?');
      whereArgs.add(estado);
    }

    final rows = await db.query(
      tableName,
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'cred_id DESC',
    );

    return rows.map(Credito.fromMap).toList();
  }

  Future<Credito?> getCreditoById(int id) async {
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

  Future<int> insertCredito(Credito credito) async {
    final db = await getDatabase();
    return db.insert(
      tableName,
      credito.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateCredito(Credito credito) async {
    final db = await getDatabase();
    return db.update(
      tableName,
      credito.toMap(),
      where: 'cred_id = ?',
      whereArgs: [credito.credId],
    );
  }

  Future<int> actualizarEstado(int credId, String nuevoEstado) async {
    final db = await getDatabase();
    return db.update(
      tableName,
      {'cred_estado': nuevoEstado},
      where: 'cred_id = ?',
      whereArgs: [credId],
    );
  }

  Future<int> deleteCredito(int id) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'cred_id = ?',
      whereArgs: [id],
    );
  }
}