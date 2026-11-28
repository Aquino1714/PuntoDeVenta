
import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';

class BusinessRepository {
  Future<List<Map<String, Object?>>> obtenerNegocios(
    int usuarioId,
  ) async {
    final db = await abrirBaseDeDatos();

    return db.query(
      'negocios',
      where: 'negocio_propietario_id = ?',
      whereArgs: [usuarioId],
      orderBy: 'negocio_id DESC',
    );
  }

  Future<int> registrarNegocio({
    required int usuarioId,
    required String nombre,
    required String giro,
    required String telefono,
    required bool activo,
    String? correo,
    String? direccion,
    String? rfc,
    String? logo,
  }) async {
    final db = await abrirBaseDeDatos();

    return db.insert(
      'negocios',
      {
        'negocio_nombre_comercial': nombre.trim(),
        'negocio_giro': giro,
        'negocio_telefono': telefono,
        'negocio_activo': activo ? 1 : 0,
        'negocio_correo': correo,
        'negocio_direccion': direccion,
        'negocio_rfc': rfc,
        'negocio_logo': logo,
        'negocio_propietario_id': usuarioId,
        'negocio_es_principal': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<int> actualizarNegocio({
    required int negocioId,
    required int usuarioId,
    required String nombre,
    required String giro,
    required String telefono,
    required bool activo,
    String? correo,
    String? direccion,
    String? rfc,
    String? logo,
  }) async {
    final db = await abrirBaseDeDatos();

    return db.update(
      'negocios',
      {
        'negocio_nombre_comercial': nombre.trim(),
        'negocio_giro': giro,
        'negocio_telefono': telefono,
        'negocio_activo': activo ? 1 : 0,
        'negocio_correo': correo,
        'negocio_direccion': direccion,
        'negocio_rfc': rfc,
        'negocio_logo': logo,
      },
      where: 'negocio_id = ? AND negocio_propietario_id = ?',
      whereArgs: [negocioId, usuarioId],
    );
  }

  Future<int> desactivarNegocio({
    required int negocioId,
    required int usuarioId,
  }) async {
    final db = await abrirBaseDeDatos();

    return db.update(
      'negocios',
      {'negocio_activo': 0},
      where: 'negocio_id = ? AND negocio_propietario_id = ?',
      whereArgs: [negocioId, usuarioId],
    );
  }
}
