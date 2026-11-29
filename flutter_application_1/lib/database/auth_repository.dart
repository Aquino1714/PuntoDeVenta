import 'package:sqflite/sqflite.dart';

import 'database_helper.dart';
import 'password_hasher.dart';

import 'package:flutter/foundation.dart';
class CuentaInactivaException implements Exception {
  @override
  String toString() => 'Tu cuenta está desactivada. Contacta al administrador.';
}
class AuthRepository {
  /// Registra un administrador y devuelve su ID.
  Future<int> registrarAdministrador({
    required String nombre,
    required String apellidoPaterno,
    String apellidoMaterno = '',
    required String correo,
    required String password,
  }) async {
    final nombreLimpio = nombre.trim();
    final apellidoLimpio = apellidoPaterno.trim();
    final maternoLimpio = apellidoMaterno.trim();
    final correoLimpio = correo.trim().toLowerCase();

    if (nombreLimpio.isEmpty ||
        apellidoLimpio.isEmpty ||
        correoLimpio.isEmpty ||
        password.isEmpty) {
      throw ArgumentError('Todos los campos obligatorios deben completarse');
    }

    final passwordHash = PasswordHasher.hashPassword(password);
    final db = await abrirBaseDeDatos();

    return db.transaction((txn) async {
      final resultado = await txn.rawQuery('PRAGMA table_info(usuarios)');

      final columnas = resultado.map((fila) => fila['name'] as String).toSet();

      final correoExistente = await txn.rawQuery(
        '''
        SELECT usuario_id
        FROM usuarios
        WHERE LOWER(TRIM(usuario_correo)) = ?
        LIMIT 1
        ''',
        [correoLimpio],
      );

      if (correoExistente.isNotEmpty) {
        throw StateError('El correo electrónico ya está registrado');
      }

      final rol = await txn.query(
        'roles',
        columns: ['rol_id'],
        where: 'rol_id = ?',
        whereArgs: [1],
        limit: 1,
      );

      if (rol.isEmpty) {
        throw StateError('No existe el rol de administrador');
      }

      final datos = <String, Object?>{
        'usuario_correo': correoLimpio,
        'usuario_password': passwordHash,
        'rol_id': 1,
      };

      if (columnas.contains('usuario_nombre')) {
        datos['usuario_nombre'] = nombreLimpio;
      }

      if (columnas.contains('usuario_apellido_paterno')) {
        datos['usuario_apellido_paterno'] = apellidoLimpio;
      }

      if (columnas.contains('usuario_apellido')) {
        datos['usuario_apellido'] = apellidoLimpio;
      }

      if (columnas.contains('usuario_apellido_materno')) {
        datos['usuario_apellido_materno'] = maternoLimpio.isEmpty
            ? null
            : maternoLimpio;
      }

      if (columnas.contains('usuario_nombre_usuario')) {
        datos['usuario_nombre_usuario'] = null;
      }

      if (columnas.contains('usuario_rol')) {
        datos['usuario_rol'] = 'administrador';
      }

      if (columnas.contains('usuario_activo')) {
        datos['usuario_activo'] = 1;
      }

      if (columnas.contains('negocio_id')) {
        datos['negocio_id'] = null;
      }

      return txn.insert(
        'usuarios',
        datos,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    });
  }

  /// Inicia sesión y devuelve los datos del usuario.

  /// Inicia sesión y devuelve los datos del usuario junto con su rol.
  Future<Map<String, Object?>?> iniciarSesion({
    required String correo,
    required String password,
  }) async {
    final correoLimpio = correo.trim().toLowerCase();

    if (correoLimpio.isEmpty || password.isEmpty) {
      return null;
    }

    final db = await abrirBaseDeDatos();

    final resultado = await db.rawQuery(
      '''
      SELECT
        usuarios.*,
        roles.rol_nombre AS rol_nombre
      FROM usuarios
      INNER JOIN roles ON usuarios.rol_id = roles.rol_id
      WHERE LOWER(TRIM(usuarios.usuario_correo)) = ?
      LIMIT 1
      ''',
      [correoLimpio],
    );

    if (resultado.isEmpty) {
      return null;
    }

    final usuario = resultado.first;
    debugPrint('=== DIAGNÓSTICO LOGIN ===');
    debugPrint('CORREO BUSCADO: $correoLimpio');
    debugPrint('CORREO EN BD: ${usuario['usuario_correo']}');
    debugPrint('ID: ${usuario['usuario_id']}');
    debugPrint('ACTIVO: ${usuario['usuario_activo']}');
    debugPrint('HASH EXISTE: ${usuario['usuario_password'] != null}');
    debugPrint('HASH FORMATO: ${(usuario['usuario_password'] as String?)?.split(r'$').first}');
    debugPrint('========================');

    final passwordGuardada = usuario['usuario_password'] as String?;

if (passwordGuardada == null ||
    !PasswordHasher.verifyPassword(password, passwordGuardada)) {
  return null;
}

if (usuario['usuario_activo'] != null &&
    usuario['usuario_activo'] != 1) {
  throw CuentaInactivaException();
}

    debugPrint('=== USUARIO AUTENTICADO ===');
    debugPrint('ID: ${usuario['usuario_id']}');
    debugPrint('CORREO: ${usuario['usuario_correo']}');
    debugPrint('NOMBRE: ${usuario['usuario_nombre']}');
    debugPrint('ROL: ${usuario['rol_nombre']}');
    debugPrint('===========================');

    return usuario;
  }

  /// Obtiene los datos del perfil de un usuario por su ID.
  Future<Map<String, Object?>?> obtenerPerfil({required int usuarioId}) async {
    final db = await abrirBaseDeDatos();

    final resultado = await db.query(
      'usuarios',
      where: 'usuario_id = ?',
      whereArgs: [usuarioId],
      limit: 1,
    );
    debugPrint('RESULTADOS ENCONTRADOS: ${resultado.length}');

    if (resultado.isEmpty) {
      return null;
    }

    return resultado.first;
  }

  /// Actualiza los datos personales del usuario autenticado.
  Future<void> actualizarPerfil({
    required int usuarioId,
    required String nombreCompleto,
    required String correo,
    required String telefono,
  }) async {
    final nombreLimpio = nombreCompleto.trim();
    final correoLimpio = correo.trim().toLowerCase();
    final telefonoLimpio = telefono.trim();

    if (nombreLimpio.isEmpty) {
      throw ArgumentError('El nombre es obligatorio.');
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(correoLimpio)) {
      throw ArgumentError('Ingresa un correo electrónico válido.');
    }

    // Separar el nombre completo.
    final partesNombre = nombreLimpio.split(RegExp(r'\s+'));

    final nombre = partesNombre.first;

    final apellido = partesNombre.length > 1
        ? partesNombre.skip(1).join(' ')
        : '';

    final db = await abrirBaseDeDatos();

    await db.transaction((txn) async {
      final usuario = await txn.query(
        'usuarios',
        columns: ['usuario_id'],
        where: 'usuario_id = ?',
        whereArgs: [usuarioId],
        limit: 1,
      );

      if (usuario.isEmpty) {
        throw StateError('No se encontró el usuario.');
      }

      // Comprobar que el correo no pertenezca a otro usuario.
      final correoExistente = await txn.rawQuery(
        '''
        SELECT usuario_id
        FROM usuarios
        WHERE LOWER(TRIM(usuario_correo)) = ?
          AND usuario_id != ?
        LIMIT 1
        ''',
        [correoLimpio, usuarioId],
      );

      if (correoExistente.isNotEmpty) {
        throw StateError('Ese correo ya está registrado por otro usuario.');
      }

      // Detectar las columnas disponibles en la base de datos.
      final columnasResultado = await txn.rawQuery(
        'PRAGMA table_info(usuarios)',
      );

      final columnas = columnasResultado
          .map((fila) => fila['name'] as String)
          .toSet();

      // Preparar los datos que se actualizarán.
      final datosActualizar = <String, Object?>{'usuario_correo': correoLimpio};

      if (columnas.contains('usuario_telefono')) {
        datosActualizar['usuario_telefono'] = telefonoLimpio.isEmpty
            ? null
            : telefonoLimpio;
      }

      if (columnas.contains('usuario_nombre')) {
        datosActualizar['usuario_nombre'] = nombre;
      }

      // Mantener sincronizadas las columnas de apellidos.
      if (columnas.contains('usuario_apellido')) {
        datosActualizar['usuario_apellido'] = apellido;
      }

      if (columnas.contains('usuario_apellido_paterno')) {
        datosActualizar['usuario_apellido_paterno'] = apellido;
      }

      // El apellido completo ya se guarda en el campo anterior.
      if (columnas.contains('usuario_apellido_materno')) {
        datosActualizar['usuario_apellido_materno'] = null;
      }

      final filasActualizadas = await txn.update(
        'usuarios',
        datosActualizar,
        where: 'usuario_id = ?',
        whereArgs: [usuarioId],
      );

      if (filasActualizadas == 0) {
        throw StateError('No se pudo actualizar el perfil.');
      }
    });
  }

  /// Verifica la contraseña actual y guarda la nueva contraseña protegida.
  Future<void> cambiarPassword({
    required int usuarioId,
    required String passwordActual,
    required String passwordNueva,
  }) async {
    if (passwordActual.isEmpty || passwordNueva.isEmpty) {
      throw ArgumentError('Completa todos los campos de contraseña.');
    }

    if (passwordNueva.length < 8) {
      throw ArgumentError(
        'La nueva contraseña debe tener al menos 8 caracteres.',
      );
    }

    if (passwordActual == passwordNueva) {
      throw ArgumentError(
        'La nueva contraseña debe ser diferente a la actual.',
      );
    }

    final db = await abrirBaseDeDatos();

    await db.transaction((txn) async {
      final resultado = await txn.query(
        'usuarios',
        columns: ['usuario_password'],
        where: 'usuario_id = ?',
        whereArgs: [usuarioId],
        limit: 1,
      );

      if (resultado.isEmpty) {
        throw StateError('No se encontró el usuario.');
      }

      final passwordGuardada = resultado.first['usuario_password'] as String?;

      if (passwordGuardada == null ||
          !PasswordHasher.verifyPassword(passwordActual, passwordGuardada)) {
        throw StateError('La contraseña actual es incorrecta.');
      }

      final nuevoHash = PasswordHasher.hashPassword(passwordNueva);

      final filas = await txn.update(
        'usuarios',
        {'usuario_password': nuevoHash},
        where: 'usuario_id = ?',
        whereArgs: [usuarioId],
      );

      if (filas == 0) {
        throw StateError('No se pudo actualizar la contraseña.');
      }
    });
  }
}
