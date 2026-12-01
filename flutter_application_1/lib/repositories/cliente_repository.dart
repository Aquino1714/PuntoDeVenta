import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../database/sesion_usuario.dart';
import '../database/finanzas_repository.dart';
import '../models/cliente.dart';

class ClienteRepository {
  Future<Database> get _db => abrirBaseDeDatos();

  int get _negocioId {
    final id = SesionUsuario.negocioId;
    if (id == null || id <= 0) {
      throw StateError('No hay un negocio seleccionado.');
    }
    return id;
  }

  Future<List<Cliente>> listar({bool incluirInactivos = false}) async {
    final db = await _db;
    final negocioId = _negocioId;

    final filas = await db.query(
      'clientes',
      where: incluirInactivos
          ? 'cliente_negocio_id = ?'
          : 'cliente_negocio_id = ? AND cliente_activo = 1',
      whereArgs: [negocioId],
      orderBy: 'cliente_nombre COLLATE NOCASE',
    );

    return filas.map(Cliente.fromMap).toList();
  }

  Future<Cliente?> obtenerPorId(int id) async {
    final db = await _db;
    final filas = await db.query(
      'clientes',
      where: 'cliente_id = ? AND cliente_negocio_id = ?',
      whereArgs: [id, _negocioId],
      limit: 1,
    );

    if (filas.isEmpty) return null;
    return Cliente.fromMap(filas.first);
  }

  Future<int> registrar(Cliente cliente) async {
    final db = await _db;
    final negocioId = _negocioId;

    return db.transaction((txn) async {
      final duplicado = await txn.query(
        'clientes',
        columns: ['cliente_id'],
        where: '''
          cliente_negocio_id = ?
          AND (
            cliente_telefono = ?
            OR LOWER(cliente_correo) = LOWER(?)
          )
        ''',
        whereArgs: [
          negocioId,
          cliente.clienteTelefono ?? '',
          cliente.clienteCorreo ?? '',
        ],
      );

      if (duplicado.isNotEmpty) {
        throw StateError('Ya existe un cliente con ese teléfono o correo.');
      }

      return txn.insert('clientes', {
        'cliente_negocio_id': negocioId,
        'cliente_nombre': cliente.clienteNombre,
        'cliente_apellido_paterno': cliente.clienteApellidoPaterno,
        'cliente_apellido_materno': cliente.clienteApellidoMaterno,
        'cliente_telefono': cliente.clienteTelefono,
        'cliente_correo': cliente.clienteCorreo,
        'cliente_direccion': cliente.clienteDireccion,
        'cliente_tipo_pago_habitual': cliente.clienteTipoPagoHabitual,
        'cliente_activo': 1,
      });
    });
  }

  Future<void> actualizar(Cliente cliente) async {
    final id = cliente.clienteId;
    if (id == null) throw ArgumentError('El cliente no tiene ID.');

    final db = await _db;
    final negocioId = _negocioId;

    final duplicados = await db.query(
      'clientes',
      columns: ['cliente_id'],
      where: '''
        cliente_negocio_id = ?
        AND cliente_id != ?
        AND (
          cliente_telefono = ?
          OR LOWER(cliente_correo) = LOWER(?)
        )
      ''',
      whereArgs: [
        negocioId,
        id,
        cliente.clienteTelefono ?? '',
        cliente.clienteCorreo ?? '',
      ],
    );

    if (duplicados.isNotEmpty) {
      throw StateError('Otro cliente ya utiliza ese teléfono o correo.');
    }

    final filas = await db.update(
      'clientes',
      {
        'cliente_nombre': cliente.clienteNombre,
        'cliente_apellido_paterno': cliente.clienteApellidoPaterno,
        'cliente_apellido_materno': cliente.clienteApellidoMaterno,
        'cliente_telefono': cliente.clienteTelefono,
        'cliente_correo': cliente.clienteCorreo,
        'cliente_direccion': cliente.clienteDireccion,
        'cliente_tipo_pago_habitual': cliente.clienteTipoPagoHabitual,
      },
      where: 'cliente_id = ? AND cliente_negocio_id = ?',
      whereArgs: [id, negocioId],
    );

    if (filas == 0) {
      throw StateError('No se encontró el cliente en este negocio.');
    }
  }

  Future<void> cambiarEstado(int id, bool activo) async {
    final db = await _db;

    final filas = await db.update(
      'clientes',
      {'cliente_activo': activo ? 1 : 0},
      where: 'cliente_id = ? AND cliente_negocio_id = ?',
      whereArgs: [id, _negocioId],
    );

    if (filas == 0) {
      throw StateError('No se encontró el cliente.');
    }
  }

  /// Créditos del cliente con total abonado y saldo pendiente.
  Future<List<Map<String, dynamic>>> obtenerCreditos(int clienteId) async {
    final db = await _db;

    return db.rawQuery(
      '''
      SELECT
        c.cred_id,
        c.cred_venta_id,
        c.cred_cliente_id,
        c.cred_monto_total,
        c.cred_plazo,
        c.cred_fecha_inicio,
        c.cred_fecha_vencimiento,
        c.cred_estado,
        v.venta_fecha,
        COALESCE((
          SELECT SUM(p.pago_cred_monto)
          FROM pagos_credito p
          WHERE p.pago_cred_credito_id = c.cred_id
        ), 0) AS total_abonado,
        MAX(
          c.cred_monto_total - COALESCE((
            SELECT SUM(p.pago_cred_monto)
            FROM pagos_credito p
            WHERE p.pago_cred_credito_id = c.cred_id
          ), 0),
          0
        ) AS saldo_pendiente
      FROM creditos c
      INNER JOIN ventas v ON v.venta_id = c.cred_venta_id
      WHERE c.cred_cliente_id = ?
        AND v.venta_negocio_id = ?
      ORDER BY c.cred_id DESC
      ''',
      [clienteId, _negocioId],
    );
  }

  Future<double> obtenerSaldoCliente(int clienteId) async {
    final db = await _db;

    final filas = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(
        MAX(
          c.cred_monto_total - COALESCE((
            SELECT SUM(p.pago_cred_monto)
            FROM pagos_credito p
            WHERE p.pago_cred_credito_id = c.cred_id
          ), 0),
          0
        )
      ), 0) AS saldo
      FROM creditos c
      INNER JOIN ventas v ON v.venta_id = c.cred_venta_id
      WHERE c.cred_cliente_id = ?
        AND v.venta_negocio_id = ?
      ''',
      [clienteId, _negocioId],
    );

    return (filas.first['saldo'] as num?)?.toDouble() ?? 0;
  }

  Future<double> obtenerSaldoTotalClientes() async {
    final db = await _db;

    final filas = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(
        MAX(
          c.cred_monto_total - COALESCE((
            SELECT SUM(p.pago_cred_monto)
            FROM pagos_credito p
            WHERE p.pago_cred_credito_id = c.cred_id
          ), 0),
          0
        )
      ), 0) AS saldo
      FROM creditos c
      INNER JOIN ventas v ON v.venta_id = c.cred_venta_id
      WHERE v.venta_negocio_id = ?
      ''',
      [_negocioId],
    );

    return (filas.first['saldo'] as num?)?.toDouble() ?? 0;
  }

  /// Registra un abono y su ingreso financiero de forma atómica.
  Future<void> registrarAbono({
    required int creditoId,
    required double monto,
    required String metodo,
    String? referencia,
  }) async {
    if (monto <= 0) {
      throw ArgumentError('El monto del abono debe ser mayor a cero.');
    }

    final metodoNormalizado = metodo.toLowerCase();
    if (!['efectivo', 'transferencia'].contains(metodoNormalizado)) {
      throw ArgumentError('El método de pago no es válido.');
    }

    final negocioId = _negocioId;

    final cuentas = await FinanzasRepository().obtenerCuentas(
      negocioId: negocioId,
    );

    final tipoCuenta = metodoNormalizado == 'efectivo'
        ? 'efectivo'
        : 'cuenta_bancaria';

    final cuentaDestino = cuentas.where((cuenta) => cuenta.tipo == tipoCuenta);

    if (cuentaDestino.isEmpty) {
      throw StateError('No se encontró la cuenta financiera de destino.');
    }

    final cuenta = cuentaDestino.first;
    final db = await _db;

    await db.transaction((txn) async {
      final filas = await txn.rawQuery(
        '''
        SELECT
          c.cred_id,
          c.cred_monto_total,
          c.cred_fecha_vencimiento,
          COALESCE((
            SELECT SUM(p.pago_cred_monto)
            FROM pagos_credito p
            WHERE p.pago_cred_credito_id = c.cred_id
          ), 0) AS total_abonado
        FROM creditos c
        INNER JOIN ventas v ON v.venta_id = c.cred_venta_id
        WHERE c.cred_id = ?
          AND v.venta_negocio_id = ?
        LIMIT 1
        ''',
        [creditoId, negocioId],
      );

      if (filas.isEmpty) {
        throw StateError('No se encontró el crédito en este negocio.');
      }

      final credito = filas.first;
      final total = (credito['cred_monto_total'] as num).toDouble();
      final abonado = (credito['total_abonado'] as num).toDouble();
      final saldo = total - abonado;

      if (saldo <= 0) {
        throw StateError('Este crédito ya está pagado.');
      }

      if (monto > saldo + 0.001) {
        throw StateError('El abono supera el saldo pendiente.');
      }

      final fecha = DateTime.now();
      final fechaIso =
          '${fecha.year.toString().padLeft(4, '0')}-'
          '${fecha.month.toString().padLeft(2, '0')}-'
          '${fecha.day.toString().padLeft(2, '0')} '
          '${fecha.hour.toString().padLeft(2, '0')}:'
          '${fecha.minute.toString().padLeft(2, '0')}:'
          '${fecha.second.toString().padLeft(2, '0')}';

      await txn.insert('pagos_credito', {
        'pago_cred_credito_id': creditoId,
        'pago_cred_monto': monto,
        'pago_cred_metodo_pago': metodoNormalizado,
        'pago_cred_referencia': referencia,
        'pago_cred_fecha': fechaIso,
      });

      final nuevoAbonado = abonado + monto;
      final nuevoSaldo = total - nuevoAbonado;

      final vencimiento = DateTime.tryParse(
        credito['cred_fecha_vencimiento'] as String? ?? '',
      );

      final estado = nuevoSaldo <= 0.01
          ? 'pagado'
          : vencimiento != null && vencimiento.isBefore(fecha)
          ? 'vencido'
          : 'vigente';

      await txn.update(
        'creditos',
        {'cred_estado': estado},
        where: 'cred_id = ?',
        whereArgs: [creditoId],
      );

      final actualizada = await txn.rawUpdate(
        '''
        UPDATE cuentas
        SET cuenta_saldo_actual = cuenta_saldo_actual + ?
        WHERE cuenta_id = ?
          AND cuenta_negocio_id = ?
        ''',
        [monto, cuenta.id, negocioId],
      );

      if (actualizada != 1) {
        throw StateError('No se pudo actualizar la cuenta financiera.');
      }

      await txn.insert('movimientos_financieros', {
        'mov_fin_negocio_id': negocioId,
        'mov_fin_cuenta_id': cuenta.id,
        'mov_fin_categoria_gasto_id': null,
        'mov_fin_tipo': 'ingreso',
        'mov_fin_subtipo': 'abono_credito',
        'mov_fin_concepto': 'Abono de crédito #$creditoId',
        'mov_fin_monto': monto,
        'mov_fin_metodo_pago': metodoNormalizado,
        'mov_fin_fecha': fechaIso,
      });
    });
  }

  Future<List<Map<String, dynamic>>> obtenerHistorialAbonos(
    int clienteId,
  ) async {
    final db = await _db;

    return db.rawQuery(
      '''
      SELECT
        p.pago_cred_id,
        p.pago_cred_credito_id,
        p.pago_cred_monto,
        p.pago_cred_metodo_pago,
        p.pago_cred_referencia,
        p.pago_cred_fecha,
        c.cred_venta_id
      FROM pagos_credito p
      INNER JOIN creditos c
        ON c.cred_id = p.pago_cred_credito_id
      INNER JOIN ventas v
        ON v.venta_id = c.cred_venta_id
      WHERE c.cred_cliente_id = ?
        AND v.venta_negocio_id = ?
      ORDER BY p.pago_cred_fecha DESC, p.pago_cred_id DESC
      ''',
      [clienteId, _negocioId],
    );
  }
}
