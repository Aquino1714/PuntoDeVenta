import 'database_helper.dart';
import 'password_hasher.dart';
import 'sesion_usuario.dart';
import '../data/data.dart';

class EmpleadoRepository {
  /// Registra al empleado y crea su cuenta de acceso.
  /// Ambas operaciones se realizan en una sola transacción.
  Future<int> registrarEmpleado({
    required String nombre,
    required String telefono,
    required String correo,
    required String password,
    String direccion = '',
    required String puesto,
    required String turno,
    required double sueldoBase,
    required String periodicidadPago,
    String contactoEmergencia = '',
    bool atender = true,
    bool autorizarCreditos = false,
    bool consultarReportes = false,
  }) async {
    final usuarioId = SesionUsuario.usuarioId;
    final negocioId = SesionUsuario.negocioId;

    if (usuarioId == null || negocioId == null) {
      throw Exception('No hay una sesión o negocio seleccionado.');
    }

    if (!SesionUsuario.esAdministrador) {
      throw Exception('Solo un administrador puede registrar empleados.');
    }

    final nombreLimpio = nombre.trim();
    final correoLimpio = correo.trim().toLowerCase();
    final telefonoLimpio = telefono.trim();
    final puestoLimpio = puesto.trim();
    final passwordLimpia = password;

    if (nombreLimpio.isEmpty ||
        correoLimpio.isEmpty ||
        passwordLimpia.isEmpty ||
        puestoLimpio.isEmpty) {
      throw Exception('Completa los campos obligatorios.');
    }

    if (sueldoBase <= 0) {
      throw Exception('El sueldo debe ser mayor que cero.');
    }

    final periodicidad = periodicidadPago.trim().toLowerCase();

    if (!['semanal', 'quincenal', 'mensual'].contains(periodicidad)) {
      throw Exception('La periodicidad de pago no es válida.');
    }

    final db = await abrirBaseDeDatos();

    return db.transaction((txn) async {
      // Verificar que el negocio pertenezca al administrador.
      final negocios = await txn.query(
        'negocios',
        columns: ['negocio_id'],
        where: '''
          negocio_id = ?
          AND negocio_propietario_id = ?
          AND negocio_activo = 1
        ''',
        whereArgs: [negocioId, usuarioId],
        limit: 1,
      );

      if (negocios.isEmpty) {
        throw Exception('No puedes registrar empleados en este negocio.');
      }

      // Comprobar que el correo no esté registrado.
      final usuariosExistentes = await txn.query(
        'usuarios',
        columns: ['usuario_id'],
        where: 'LOWER(TRIM(usuario_correo)) = ?',
        whereArgs: [correoLimpio],
        limit: 1,
      );

      if (usuariosExistentes.isNotEmpty) {
        throw Exception('Este correo ya está registrado.');
      }

      // Crear la cuenta de acceso del empleado.
      // Crear la cuenta de acceso del empleado.
      final datosUsuario = <String, Object?>{
        'usuario_correo': correoLimpio,
        'usuario_password': PasswordHasher.hashPassword(passwordLimpia),
        'rol_id': 2,
        'usuario_activo': 1,
        'usuario_nombre': nombreLimpio,
        'usuario_apellido': '',
        'usuario_apellido_materno': '',
        'negocio_id': negocioId,
        'usuario_telefono': telefonoLimpio,
      };

      // Compatibilidad con bases de datos antiguas que conservan usuario_rol.
      final columnasUsuarios = await txn.rawQuery(
        'PRAGMA table_info(usuarios)',
      );

      final tieneUsuarioRol = columnasUsuarios.any(
        (columna) => columna['name'] == 'usuario_rol',
      );

      if (tieneUsuarioRol) {
        datosUsuario['usuario_rol'] = 'empleado';
      }

      final nuevoUsuarioId = await txn.insert('usuarios', datosUsuario);

      // Crear el registro laboral.
      final empleadoId = await txn.insert('empleados', {
        'empleado_negocio_id': negocioId,
        'empleado_usuario_id': nuevoUsuarioId,
        'empleado_nombre': nombreLimpio,
        'empleado_telefono': telefonoLimpio,
        'empleado_direccion': direccion.trim(),
        'empleado_puesto': puestoLimpio,
        'empleado_turno': turno.trim(),
        'empleado_contacto_emergencia': contactoEmergencia.trim(),
        'empleado_sueldo_base': sueldoBase,
        'empleado_periodicidad_pago': periodicidad,
        'empleado_activo': 1,
      });

      // Guardar permisos particulares del empleado.
      await txn.insert('permisos_usuario', {
        'permiso_usuario_id': nuevoUsuarioId,
        'permiso_negocio_id': negocioId,
        'permiso_registrar_ventas': 0,
        'permiso_registrar_pagos': 0,
        'permiso_consultar_clientes': 0,
        'permiso_registrar_pedidos': 0,
        'permiso_atender_clientes': atender ? 1 : 0,
        'permiso_autorizar_creditos': autorizarCreditos ? 1 : 0,
        'permiso_consultar_reportes': consultarReportes ? 1 : 0,
      });

      return empleadoId;
    });
  }

  /// Obtiene los empleados activos del negocio seleccionado.

  /// Obtiene los empleados del negocio seleccionado.
  /// Puede incluir tanto activos como inactivos.
  Future<List<Empleado>> obtenerEmpleados({
    bool incluirInactivos = false,
  }) async {
    final negocioId = SesionUsuario.negocioId;

    if (negocioId == null) {
      return [];
    }

    final db = await abrirBaseDeDatos();

    final registros = await db.rawQuery(
      '''
      SELECT
        e.*,
        COALESCE(u.usuario_correo, '') AS correo,
        COALESCE(p.permiso_atender_clientes, 1) AS atender,
        COALESCE(p.permiso_autorizar_creditos, 0) AS autorizar,
        COALESCE(p.permiso_consultar_reportes, 0) AS reportes
      FROM empleados e
      LEFT JOIN usuarios u
        ON u.usuario_id = e.empleado_usuario_id
      LEFT JOIN permisos_usuario p
        ON p.permiso_usuario_id = e.empleado_usuario_id
        AND p.permiso_negocio_id = e.empleado_negocio_id
      WHERE e.empleado_negocio_id = ?
        AND (? = 1 OR e.empleado_activo = 1)
      ORDER BY e.empleado_nombre COLLATE NOCASE
      ''',
      [negocioId, incluirInactivos ? 1 : 0],
    );

    final empleados = <Empleado>[];

    for (final registro in registros) {
      final empleadoId = (registro['empleado_id'] as num).toInt();

      final pagos = await obtenerPagosEmpleado(empleadoId);

      final periodicidad =
          registro['empleado_periodicidad_pago']?.toString() ?? 'quincenal';

      empleados.add(
        Empleado(
          id: empleadoId,
          nombre: registro['empleado_nombre']?.toString() ?? '',
          telefono: registro['empleado_telefono']?.toString() ?? '',
          correo: registro['correo']?.toString() ?? '',
          direccion: registro['empleado_direccion']?.toString() ?? '',
          cargo: registro['empleado_puesto']?.toString() ?? '',
          turno: registro['empleado_turno']?.toString() ?? '',
          salario: (registro['empleado_sueldo_base'] as num).toDouble(),
          periodicidad: _formatearPeriodicidad(periodicidad),
          emergencia:
              registro['empleado_contacto_emergencia']?.toString() ?? '',
          atender: (registro['atender'] as num).toInt() == 1,
          autorizar: (registro['autorizar'] as num).toInt() == 1,
          reportes: (registro['reportes'] as num).toInt() == 1,
          activo: (registro['empleado_activo'] as num).toInt() == 1,
          periodos: pagos,
        ),
      );
    }

    return empleados;
  }

  /// Obtiene el historial de pagos de un empleado.
  Future<List<Periodo>> obtenerPagosEmpleado(int empleadoId) async {
    final db = await abrirBaseDeDatos();

    final negocioId = SesionUsuario.negocioId;

    if (negocioId == null) {
      return [];
    }

    final pagos = await db.rawQuery(
      '''
      SELECT
        pn.nomina_concepto,
        pn.nomina_monto_pagado,
        pn.nomina_fecha_pago
      FROM pagos_nomina pn
      INNER JOIN empleados e
        ON e.empleado_id = pn.nomina_empleado_id
      WHERE pn.nomina_empleado_id = ?
        AND e.empleado_negocio_id = ?
      ORDER BY pn.nomina_fecha_pago DESC, pn.nomina_id DESC
      ''',
      [empleadoId, negocioId],
    );

    return pagos.map((pago) {
      final concepto = pago['nomina_concepto']?.toString().trim() ?? '';
      final fecha = pago['nomina_fecha_pago']?.toString() ?? '';
      final monto = (pago['nomina_monto_pagado'] as num).toDouble();

      final titulo = concepto.isNotEmpty
          ? concepto
          : 'Pago del $fecha · ${money(monto)}';

      return Periodo(titulo, 'Pagada');
    }).toList();
  }

  /// Calcula la suma de los sueldos base de los empleados activos.
  Future<double> obtenerNominaMensual() async {
    final negocioId = SesionUsuario.negocioId;

    if (negocioId == null) {
      return 0;
    }

    final db = await abrirBaseDeDatos();

    final resultado = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(empleado_sueldo_base), 0) AS total
      FROM empleados
      WHERE empleado_negocio_id = ?
        AND empleado_activo = 1
      ''',
      [negocioId],
    );

    return (resultado.first['total'] as num).toDouble();
  }

  String _formatearPeriodicidad(String valor) {
    switch (valor.toLowerCase()) {
      case 'semanal':
        return 'Semanal';
      case 'quincenal':
        return 'Quincenal';
      case 'mensual':
        return 'Mensual';
      default:
        return valor;
    }
  }

  /// Actualiza los datos laborales, la cuenta y los permisos del empleado.
  Future<void> actualizarEmpleado({
    required int empleadoId,
    required String nombre,
    required String telefono,
    required String correo,
    String direccion = '',
    required String puesto,
    required String turno,
    required double sueldoBase,
    required String periodicidadPago,
    String contactoEmergencia = '',
    bool atender = true,
    bool autorizarCreditos = false,
    bool consultarReportes = false,
  }) async {
    final usuarioId = SesionUsuario.usuarioId;
    final negocioId = SesionUsuario.negocioId;

    if (usuarioId == null || negocioId == null) {
      throw Exception('No hay una sesión o negocio seleccionado.');
    }

    if (!SesionUsuario.esAdministrador) {
      throw Exception('Solo un administrador puede editar empleados.');
    }

    final nombreLimpio = nombre.trim();
    final telefonoLimpio = telefono.trim();
    final correoLimpio = correo.trim().toLowerCase();
    final puestoLimpio = puesto.trim();
    final periodicidad = periodicidadPago.trim().toLowerCase();

    if (nombreLimpio.isEmpty || correoLimpio.isEmpty || puestoLimpio.isEmpty) {
      throw Exception('Completa los datos obligatorios.');
    }

    if (!['semanal', 'quincenal', 'mensual'].contains(periodicidad)) {
      throw Exception('La periodicidad de pago no es válida.');
    }

    if (sueldoBase <= 0) {
      throw Exception('El sueldo debe ser mayor a cero.');
    }

    final db = await abrirBaseDeDatos();

    await db.transaction((txn) async {
      final empleados = await txn.query(
        'empleados',
        columns: ['empleado_usuario_id'],
        where: 'empleado_id = ? AND empleado_negocio_id = ?',
        whereArgs: [empleadoId, negocioId],
        limit: 1,
      );

      if (empleados.isEmpty) {
        throw Exception('El empleado no pertenece a este negocio.');
      }

      final empleadoUsuarioId = empleados.first['empleado_usuario_id'] as int?;

      if (empleadoUsuarioId != null) {
        final negocio = await txn.query(
          'negocios',
          columns: ['negocio_id'],
          where: 'negocio_id = ? AND negocio_propietario_id = ?',
          whereArgs: [negocioId, usuarioId],
          limit: 1,
        );

        if (negocio.isEmpty) {
          throw Exception('No tienes permiso para editar este empleado.');
        }

        final correoExistente = await txn.query(
          'usuarios',
          columns: ['usuario_id'],
          where: '''
            LOWER(TRIM(usuario_correo)) = ?
            AND usuario_id != ?
          ''',
          whereArgs: [correoLimpio, empleadoUsuarioId],
          limit: 1,
        );

        if (correoExistente.isNotEmpty) {
          throw Exception('Este correo ya está registrado.');
        }

        await txn.update(
          'usuarios',
          {
            'usuario_correo': correoLimpio,
            'usuario_nombre': nombreLimpio,
            'usuario_telefono': telefonoLimpio,
          },
          where: 'usuario_id = ?',
          whereArgs: [empleadoUsuarioId],
        );
      }

      await txn.update(
        'empleados',
        {
          'empleado_nombre': nombreLimpio,
          'empleado_telefono': telefonoLimpio,
          'empleado_direccion': direccion.trim(),
          'empleado_puesto': puestoLimpio,
          'empleado_turno': turno.trim(),
          'empleado_sueldo_base': sueldoBase,
          'empleado_periodicidad_pago': periodicidad,
          'empleado_contacto_emergencia': contactoEmergencia.trim(),
        },
        where: 'empleado_id = ? AND empleado_negocio_id = ?',
        whereArgs: [empleadoId, negocioId],
      );

      if (empleadoUsuarioId != null) {
        final permisos = {
          'permiso_atender_clientes': atender ? 1 : 0,
          'permiso_autorizar_creditos': autorizarCreditos ? 1 : 0,
          'permiso_consultar_reportes': consultarReportes ? 1 : 0,
        };

        final actualizados = await txn.update(
          'permisos_usuario',
          permisos,
          where: 'permiso_usuario_id = ? AND permiso_negocio_id = ?',
          whereArgs: [empleadoUsuarioId, negocioId],
        );

        if (actualizados == 0) {
          await txn.insert('permisos_usuario', {
            'permiso_usuario_id': empleadoUsuarioId,
            'permiso_negocio_id': negocioId,
            'permiso_registrar_ventas': 0,
            'permiso_registrar_pagos': 0,
            'permiso_consultar_clientes': 0,
            'permiso_registrar_pedidos': 0,
            ...permisos,
          });
        }
      }
    });
  }

  /// Activa o desactiva un empleado sin eliminar sus registros.
  Future<void> cambiarEstadoEmpleado({
    required int empleadoId,
    required bool activo,
  }) async {
    final usuarioId = SesionUsuario.usuarioId;
    final negocioId = SesionUsuario.negocioId;

    if (usuarioId == null || negocioId == null) {
      throw Exception('No hay una sesión o negocio seleccionado.');
    }

    if (!SesionUsuario.esAdministrador) {
      throw Exception('Solo un administrador puede cambiar el estado.');
    }

    final db = await abrirBaseDeDatos();

    await db.transaction((txn) async {
      final negocio = await txn.query(
        'negocios',
        columns: ['negocio_id'],
        where: 'negocio_id = ? AND negocio_propietario_id = ?',
        whereArgs: [negocioId, usuarioId],
        limit: 1,
      );

      if (negocio.isEmpty) {
        throw Exception('No tienes permiso para modificar este negocio.');
      }

      final empleados = await txn.query(
        'empleados',
        columns: ['empleado_usuario_id'],
        where: 'empleado_id = ? AND empleado_negocio_id = ?',
        whereArgs: [empleadoId, negocioId],
        limit: 1,
      );

      if (empleados.isEmpty) {
        throw Exception('No se encontró el empleado.');
      }

      await txn.update(
        'empleados',
        {'empleado_activo': activo ? 1 : 0},
        where: 'empleado_id = ? AND empleado_negocio_id = ?',
        whereArgs: [empleadoId, negocioId],
      );

      final empleadoUsuarioId = empleados.first['empleado_usuario_id'] as int?;

      if (empleadoUsuarioId != null) {
        await txn.update(
          'usuarios',
          {'usuario_activo': activo ? 1 : 0},
          where: 'usuario_id = ?',
          whereArgs: [empleadoUsuarioId],
        );
      }
    });
  }
}
