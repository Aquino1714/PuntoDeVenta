import 'package:sqflite/sqflite.dart';

import 'database_helper.dart';

class BusinessRepository {
  /// Obtiene exclusivamente los negocios que pertenecen al administrador.
  Future<List<Map<String, Object?>>> obtenerNegocios(int usuarioId) async {
    final db = await abrirBaseDeDatos();

    return db.query(
      'negocios',
      where: 'negocio_propietario_id = ?',
      whereArgs: [usuarioId],
      orderBy: 'negocio_es_principal DESC, negocio_id DESC',
    );
  }

  /// Obtiene el negocio asignado a un empleado y verifica que
  /// tanto su cuenta como su registro laboral estén activos.
  Future<Map<String, Object?>?> obtenerNegocioEmpleado({
    required int usuarioId,
    required int negocioId,
  }) async {
    final db = await abrirBaseDeDatos();

    final resultado = await db.rawQuery(
      '''
      SELECT
        negocios.*
      FROM usuarios
      INNER JOIN empleados
        ON empleados.empleado_usuario_id = usuarios.usuario_id
      INNER JOIN negocios
        ON negocios.negocio_id = empleados.empleado_negocio_id
      WHERE usuarios.usuario_id = ?
        AND usuarios.negocio_id = ?
        AND usuarios.usuario_activo = 1
        AND empleados.empleado_activo = 1
        AND negocios.negocio_activo = 1
      LIMIT 1
      ''',
      [usuarioId, negocioId],
    );

    if (resultado.isEmpty) {
      return null;
    }

    return resultado.first;
  }

  /// Comprueba que el nombre no esté registrado para otro negocio
  /// del mismo administrador.
  Future<void> _validarNombreUnico(
    Transaction txn, {
    required int usuarioId,
    required String nombre,
    int? excluirNegocioId,
  }) async {
    final nombreNormalizado = nombre.trim().toLowerCase();

    if (nombreNormalizado.isEmpty) {
      throw StateError('El nombre comercial es obligatorio.');
    }

    final existentes = await txn.query(
      'negocios',
      columns: ['negocio_id', 'negocio_nombre_comercial'],
      where: 'negocio_propietario_id = ?',
      whereArgs: [usuarioId],
    );

    final duplicado = existentes.any((negocio) {
      final id = negocio['negocio_id'] as int;
      final nombreExistente =
          (negocio['negocio_nombre_comercial'] as String?)
              ?.trim()
              .toLowerCase() ??
          '';

      return id != excluirNegocioId && nombreExistente == nombreNormalizado;
    });

    if (duplicado) {
      throw StateError(
        'Ya tienes un negocio registrado con ese nombre. '
        'Utiliza un nombre diferente.',
      );
    }
  }

  /// Registra un negocio y asigna el principal cuando corresponde.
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

    return db.transaction((txn) async {
      await _validarNombreUnico(txn, usuarioId: usuarioId, nombre: nombre);

      final existentes = await txn.query(
        'negocios',
        columns: ['negocio_id', 'negocio_es_principal'],
        where: 'negocio_propietario_id = ?',
        whereArgs: [usuarioId],
      );

      final tienePrincipal = existentes.any(
        (negocio) => negocio['negocio_es_principal'] == 1,
      );

      // Un negocio inactivo nunca se convierte en principal.
      final esPrincipal = activo && !tienePrincipal;

      final negocioId = await txn.insert('negocios', {
        'negocio_nombre_comercial': nombre.trim(),
        'negocio_giro': giro.trim(),
        'negocio_telefono': telefono.trim(),
        'negocio_activo': activo ? 1 : 0,
        'negocio_correo': _limpiar(correo),
        'negocio_direccion': _limpiar(direccion),
        'negocio_rfc': _limpiar(rfc)?.toUpperCase(),
        'negocio_logo': _limpiar(logo),
        'negocio_propietario_id': usuarioId,
        'negocio_es_principal': esPrincipal ? 1 : 0,
      }, conflictAlgorithm: ConflictAlgorithm.abort);

      if (esPrincipal) {
        await txn.update(
          'usuarios',
          {'negocio_id': negocioId},
          where: 'usuario_id = ?',
          whereArgs: [usuarioId],
        );
      }

      return negocioId;
    });
  }

  /// Actualiza un negocio únicamente si pertenece al administrador.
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

    return db.transaction((txn) async {
      final registros = await txn.query(
        'negocios',
        columns: ['negocio_id', 'negocio_es_principal'],
        where: 'negocio_id = ? AND negocio_propietario_id = ?',
        whereArgs: [negocioId, usuarioId],
        limit: 1,
      );

      if (registros.isEmpty) {
        return 0;
      }

      await _validarNombreUnico(
        txn,
        usuarioId: usuarioId,
        nombre: nombre,
        excluirNegocioId: negocioId,
      );

      final esPrincipal = registros.first['negocio_es_principal'] == 1;

      if (esPrincipal && !activo) {
        throw StateError('No se puede desactivar el negocio principal.');
      }

      final filas = await txn.update(
        'negocios',
        {
          'negocio_nombre_comercial': nombre.trim(),
          'negocio_giro': giro.trim(),
          'negocio_telefono': telefono.trim(),
          'negocio_activo': activo ? 1 : 0,
          'negocio_correo': _limpiar(correo),
          'negocio_direccion': _limpiar(direccion),
          'negocio_rfc': _limpiar(rfc)?.toUpperCase(),
          'negocio_logo': _limpiar(logo),
        },
        where: 'negocio_id = ? AND negocio_propietario_id = ?',
        whereArgs: [negocioId, usuarioId],
      );

      // Si no existe un principal activo, el primer negocio que se
      // active pasa a ser el principal.
      if (activo && !esPrincipal) {
        final principalesActivos = await txn.query(
          'negocios',
          columns: ['negocio_id'],
          where: '''
            negocio_propietario_id = ?
            AND negocio_es_principal = 1
            AND negocio_activo = 1
          ''',
          whereArgs: [usuarioId],
          limit: 1,
        );

        if (principalesActivos.isEmpty) {
          await txn.update(
            'negocios',
            {'negocio_es_principal': 0},
            where: 'negocio_propietario_id = ?',
            whereArgs: [usuarioId],
          );

          await txn.update(
            'negocios',
            {'negocio_es_principal': 1},
            where: 'negocio_id = ? AND negocio_propietario_id = ?',
            whereArgs: [negocioId, usuarioId],
          );

          await txn.update(
            'usuarios',
            {'negocio_id': negocioId},
            where: 'usuario_id = ?',
            whereArgs: [usuarioId],
          );
        }
      }

      return filas;
    });
  }

  /// Desactiva un negocio sin eliminar sus datos.

  /// Actualiza los datos básicos del negocio sin modificar
  /// su estado, RFC, correo, logo ni relación con el administrador.
  Future<int> actualizarDatosBasicos({
    required int negocioId,
    required int usuarioId,
    required String nombre,
    required String giro,
    required String telefono,
    required String direccion,
  }) async {
    final db = await abrirBaseDeDatos();

    return db.transaction((txn) async {
      final registros = await txn.query(
        'negocios',
        columns: ['negocio_id'],
        where: '''
          negocio_id = ?
          AND negocio_propietario_id = ?
        ''',
        whereArgs: [negocioId, usuarioId],
        limit: 1,
      );

      if (registros.isEmpty) {
        throw StateError(
          'No se encontró el negocio o no tienes permiso para editarlo.',
        );
      }

      await _validarNombreUnico(
        txn,
        usuarioId: usuarioId,
        nombre: nombre,
        excluirNegocioId: negocioId,
      );

      if (giro.trim().isEmpty) {
        throw StateError('El giro del negocio es obligatorio.');
      }

      return txn.update(
        'negocios',
        {
          'negocio_nombre_comercial': nombre.trim(),
          'negocio_giro': giro.trim(),
          'negocio_telefono': telefono.trim(),
          'negocio_direccion': _limpiar(direccion),
        },
        where: '''
          negocio_id = ?
          AND negocio_propietario_id = ?
        ''',
        whereArgs: [negocioId, usuarioId],
      );
    });
  }

  /// Desactiva un negocio sin eliminar sus datos.
  Future<int> desactivarNegocio({
    required int negocioId,
    required int usuarioId,
  }) async {
    final db = await abrirBaseDeDatos();

    return db.transaction((txn) async {
      final registros = await txn.query(
        'negocios',
        columns: ['negocio_id', 'negocio_es_principal'],
        where: 'negocio_id = ? AND negocio_propietario_id = ?',
        whereArgs: [negocioId, usuarioId],
        limit: 1,
      );

      if (registros.isEmpty) {
        return 0;
      }

      if (registros.first['negocio_es_principal'] == 1) {
        throw StateError('No se puede desactivar el negocio principal.');
      }

      return txn.update(
        'negocios',
        {'negocio_activo': 0},
        where: '''
          negocio_id = ?
          AND negocio_propietario_id = ?
        ''',
        whereArgs: [negocioId, usuarioId],
      );
    });
  }

  /// Convierte cadenas vacías en null para los campos opcionales.
  String? _limpiar(String? valor) {
    final resultado = valor?.trim();
    return resultado == null || resultado.isEmpty ? null : resultado;
  }
}
