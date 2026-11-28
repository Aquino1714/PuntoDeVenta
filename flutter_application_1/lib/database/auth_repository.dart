import 'package:sqflite/sqflite.dart';

import 'database_helper.dart';
import 'password_hasher.dart';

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

    // Proteger la contraseña antes de almacenarla.
    final passwordHash = PasswordHasher.hashPassword(password);
    final db = await abrirBaseDeDatos();

    return db.transaction((txn) async {
      // Detectar las columnas disponibles.
      final resultado = await txn.rawQuery('PRAGMA table_info(usuarios)');

      final columnas = resultado.map((fila) => fila['name'] as String).toSet();

      // Evitar registros con correos duplicados.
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

      // Verificar que exista el rol administrador.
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

      // Preparar los datos según las columnas disponibles.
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

      // Insertar administrador.
      return txn.insert(
        'usuarios',
        datos,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    });
  }

  /// Inicia sesión y devuelve los datos del usuario.
  Future<Map<String, Object?>?> iniciarSesion({
    required String correo,
    required String password,
  }) async {
    final correoLimpio = correo.trim().toLowerCase();

    if (correoLimpio.isEmpty || password.isEmpty) {
      return null;
    }

    final db = await abrirBaseDeDatos();

    final resultado = await db.query(
      'usuarios',
      where: 'LOWER(TRIM(usuario_correo)) = ?',
      whereArgs: [correoLimpio],
      limit: 1,
    );

    if (resultado.isEmpty) {
      return null;
    }

    final usuario = resultado.first;

    // Verificar que la cuenta esté activa.
    if (usuario['usuario_activo'] != null && usuario['usuario_activo'] != 1) {
      return null;
    }

    final passwordGuardada = usuario['usuario_password'] as String?;

    if (passwordGuardada == null ||
        !PasswordHasher.verifyPassword(password, passwordGuardada)) {
      return null;
    }

    return usuario;
  }
}
