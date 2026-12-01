import 'package:sqflite/sqflite.dart';

import '../database/finanzas_repository.dart';
import '../models/venta.dart';
import '../models/venta_detalle.dart';

import 'package:flutter/foundation.dart';

class VentaRepository {
  static const String tableName = 'ventas';

  final Future<Database> Function() getDatabase;

  VentaRepository({required this.getDatabase});

  Future<int> insert(Venta venta) async {
    final db = await getDatabase();
    return db.insert(tableName, venta.toMap());
  }

  Future<int> registrarVentaConDetalles({
    required Venta venta,
    required List<VentaDetalle> detalles,
    String creditoPlazo = '15_dias',
  }) async {
    if (detalles.isEmpty) {
      throw ArgumentError('Agrega al menos un producto a la venta.');
    }

    if (venta.ventaNegocioId <= 0) {
      throw ArgumentError('El negocio de la venta no es válido.');
    }

    if (venta.ventaTotal <= 0 || venta.ventaDescuento < 0) {
      throw ArgumentError('El total o descuento de la venta no es válido.');
    }

    final metodo = venta.ventaMetodoPago.trim().toLowerCase();

    if (!['efectivo', 'transferencia', 'credito'].contains(metodo)) {
      throw ArgumentError('El método de pago no es válido.');
    }

    if (metodo == 'credito') {
      if (venta.ventaClienteId == null) {
        throw ArgumentError('Selecciona un cliente para otorgar crédito.');
      }

      if (!['15_dias', '1_mes'].contains(creditoPlazo)) {
        throw ArgumentError('El plazo del crédito no es válido.');
      }

      if (venta.ventaMontoPagado != 0) {
        throw ArgumentError(
          'El crédito debe registrarse sin pago inicial en este formulario.',
        );
      }
    } else if ((venta.ventaMontoPagado - venta.ventaTotal).abs() > 0.01) {
      throw ArgumentError(
        'Las ventas de contado deben registrarse pagadas por completo.',
      );
    }

    final subtotal = detalles.fold<double>(
      0,
      (total, detalle) => total + detalle.ventaDetSubtotal,
    );

    if ((subtotal - venta.ventaDescuento - venta.ventaTotal).abs() > 0.01) {
      throw ArgumentError('Los importes de la venta no coinciden.');
    }

    for (final detalle in detalles) {
      if (detalle.ventaDetProductoId <= 0 ||
          detalle.ventaDetCantidad <= 0 ||
          detalle.ventaDetPrecioUnitario < 0 ||
          detalle.ventaDetSubtotal < 0) {
        throw ArgumentError('Hay un producto con datos de venta inválidos.');
      }

      final esperado =
          detalle.ventaDetCantidad * detalle.ventaDetPrecioUnitario;

      if ((esperado - detalle.ventaDetSubtotal).abs() > 0.01) {
        throw ArgumentError('El subtotal de un producto no coincide.');
      }
    }

    // Prepara las cuentas base antes de iniciar la transacción de venta.
    CuentaFinanciera? cuentaDestino;

    if (metodo == 'efectivo' || metodo == 'transferencia') {
      final finanzas = FinanzasRepository();
      final cuentas = await finanzas.obtenerCuentas(
        negocioId: venta.ventaNegocioId,
      );

      final tipoCuenta = metodo == 'efectivo' ? 'efectivo' : 'cuenta_bancaria';

      for (final cuenta in cuentas) {
        if (cuenta.tipo == tipoCuenta) {
          cuentaDestino = cuenta;
          break;
        }
      }
      if (cuentaDestino == null) {
        throw StateError(
          'No se encontró una cuenta financiera para registrar la venta.',
        );
      }
    }

    final db = await getDatabase();

    return db.transaction((txn) async {
      // Comprueba que el cliente pertenezca al negocio.
      if (venta.ventaClienteId != null) {
        final clientes = await txn.query(
          'clientes',
          columns: ['cliente_id'],
          where: '''
            cliente_id = ?
            AND cliente_negocio_id = ?
            AND cliente_activo = 1
          ''',
          whereArgs: [venta.ventaClienteId, venta.ventaNegocioId],
          limit: 1,
        );

        if (clientes.isEmpty) {
          throw StateError(
            'El cliente no pertenece a este negocio o está inactivo.',
          );
        }
      }

      // Comprueba inventario y pertenencia antes de guardar.
      for (final detalle in detalles) {
        final productos = await txn.query(
          'productos',
          where: '''
            prod_id = ?
            AND prod_negocio_id = ?
            AND prod_activo = 1
          ''',
          whereArgs: [detalle.ventaDetProductoId, venta.ventaNegocioId],
          limit: 1,
        );

        if (productos.isEmpty) {
          throw StateError(
            'Uno de los productos no existe, está inactivo o pertenece a otro negocio.',
          );
        }

        final producto = productos.first;
        final existencias = producto['prod_unidades'] as int? ?? 0;

        if (existencias < detalle.ventaDetCantidad) {
          throw StateError(
            'Inventario insuficiente para ${producto['prod_nombre']}. Disponibles: $existencias.',
          );
        }

        if (detalle.ventaDetVarianteId != null) {
          final variantes = await txn.query(
            'variantes',
            where: '''
              var_id = ?
              AND var_producto_id = ?
            ''',
            whereArgs: [detalle.ventaDetVarianteId, detalle.ventaDetProductoId],
            limit: 1,
          );

          if (variantes.isEmpty) {
            throw StateError(
              'La variante seleccionada no pertenece al producto.',
            );
          }

          final unidadesVariante = variantes.first['var_unidades'] as int? ?? 0;

          if (unidadesVariante < detalle.ventaDetCantidad) {
            throw StateError('No hay existencias suficientes de la variante.');
          }
        }
      }

      // Guarda la venta.
      final ventaId = await txn.insert(tableName, venta.toMap());

      // Guarda los detalles y descuenta inventario.
      for (final detalle in detalles) {
        await txn.insert(
          'venta_detalle',
          detalle.copyWith(ventaDetVentaId: ventaId).toMap(),
        );

        final productoActualizado = await txn.rawUpdate(
          '''
          UPDATE productos
          SET prod_unidades = prod_unidades - ?
          WHERE prod_id = ?
            AND prod_negocio_id = ?
            AND prod_unidades >= ?
          ''',
          [
            detalle.ventaDetCantidad,
            detalle.ventaDetProductoId,
            venta.ventaNegocioId,
            detalle.ventaDetCantidad,
          ],
        );

        if (productoActualizado != 1) {
          throw StateError('No se pudo actualizar el inventario del producto.');
        }

        if (detalle.ventaDetVarianteId != null) {
          final varianteActualizada = await txn.rawUpdate(
            '''
            UPDATE variantes
            SET var_unidades = var_unidades - ?
            WHERE var_id = ?
              AND var_producto_id = ?
              AND var_unidades >= ?
            ''',
            [
              detalle.ventaDetCantidad,
              detalle.ventaDetVarianteId,
              detalle.ventaDetProductoId,
              detalle.ventaDetCantidad,
            ],
          );

          if (varianteActualizada != 1) {
            throw StateError(
              'No se pudo actualizar el inventario de la variante.',
            );
          }
        }
      }

      // Registra el crédito sin generar un ingreso todavía.
      if (metodo == 'credito') {
        final fechaInicio =
            DateTime.tryParse(venta.ventaFecha) ?? DateTime.now();

        final fechaVencimiento = creditoPlazo == '15_dias'
            ? fechaInicio.add(const Duration(days: 15))
            : DateTime(
                fechaInicio.year,
                fechaInicio.month + 1,
                fechaInicio.day,
              );

        String fechaIso(DateTime fecha) {
          final anio = fecha.year.toString().padLeft(4, '0');
          final mes = fecha.month.toString().padLeft(2, '0');
          final dia = fecha.day.toString().padLeft(2, '0');
          return '$anio-$mes-$dia';
        }

        await txn.insert('creditos', {
          'cred_venta_id': ventaId,
          'cred_cliente_id': venta.ventaClienteId,
          'cred_monto_total': venta.ventaTotal,
          'cred_plazo': creditoPlazo,
          'cred_fecha_inicio': fechaIso(fechaInicio),
          'cred_fecha_vencimiento': fechaIso(fechaVencimiento),
          'cred_estado': 'vigente',
        });

        debugPrint('[CREDITO] Crédito insertado correctamente.');
      }

      // Registra el ingreso y actualiza la cuenta en la misma transacción.
      // Registra el ingreso y actualiza la cuenta en la misma transacción.
      final cuenta = cuentaDestino;

      if (cuenta != null) {
        final monto = venta.ventaMontoPagado;

        final cuentaActualizada = await txn.rawUpdate(
          '''
    UPDATE cuentas
    SET cuenta_saldo_actual = cuenta_saldo_actual + ?
    WHERE cuenta_id = ?
      AND cuenta_negocio_id = ?
    ''',
          [monto, cuenta.id, venta.ventaNegocioId],
        );

        if (cuentaActualizada != 1) {
          throw StateError('No se pudo actualizar la cuenta financiera.');
        }

        await txn.insert('movimientos_financieros', {
          'mov_fin_negocio_id': venta.ventaNegocioId,
          'mov_fin_cuenta_id': cuenta.id,
          'mov_fin_categoria_gasto_id': null,
          'mov_fin_tipo': 'ingreso',
          'mov_fin_subtipo': 'venta',
          'mov_fin_concepto': 'Venta #$ventaId',
          'mov_fin_monto': monto,
          'mov_fin_metodo_pago': metodo,
          'mov_fin_fecha': venta.ventaFecha,
        });
      }

      return ventaId;
    });
  }

  Future<List<Venta>> getAll({int? negocioId}) async {
    final db = await getDatabase();

    if (negocioId == null) {
      throw ArgumentError('Debes indicar el negocio para consultar ventas.');
    }

    final rows = await db.query(
      tableName,
      where: 'venta_negocio_id = ?',
      whereArgs: [negocioId],
      orderBy: 'venta_id DESC',
    );

    return rows.map(Venta.fromMap).toList();
  }

  Future<Venta?> getById(int id, {int? negocioId}) async {
    final db = await getDatabase();

    if (negocioId == null) {
      throw ArgumentError('Debes indicar el negocio para consultar la venta.');
    }

    final rows = await db.query(
      tableName,
      where: 'venta_id = ? AND venta_negocio_id = ?',
      whereArgs: [id, negocioId],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return Venta.fromMap(rows.first);
  }

  Future<List<Venta>> getByClienteId(int clienteId, {int? negocioId}) async {
    final db = await getDatabase();

    if (negocioId == null) {
      throw ArgumentError('Debes indicar el negocio para consultar ventas.');
    }

    final rows = await db.query(
      tableName,
      where: 'venta_cliente_id = ? AND venta_negocio_id = ?',
      whereArgs: [clienteId, negocioId],
      orderBy: 'venta_id DESC',
    );

    return rows.map(Venta.fromMap).toList();
  }

  Future<List<Venta>> getByRangoFechas({
    required String fechaInicio,
    required String fechaFin,
    int? negocioId,
  }) async {
    final db = await getDatabase();

    if (negocioId == null) {
      throw ArgumentError('Debes indicar el negocio para consultar ventas.');
    }

    final rows = await db.query(
      tableName,
      where: '''
        venta_fecha >= ?
        AND venta_fecha <= ?
        AND venta_negocio_id = ?
      ''',
      whereArgs: [fechaInicio, fechaFin, negocioId],
      orderBy: 'venta_fecha DESC, venta_id DESC',
    );

    return rows.map(Venta.fromMap).toList();
  }

  Future<int> update(Venta venta) async {
    final db = await getDatabase();

    if (venta.ventaId == null) {
      throw ArgumentError('La venta no tiene identificador.');
    }

    return db.update(
      tableName,
      venta.toMap(),
      where: 'venta_id = ? AND venta_negocio_id = ?',
      whereArgs: [venta.ventaId, venta.ventaNegocioId],
    );
  }

  Future<int> delete(int id, {int? negocioId}) async {
    final db = await getDatabase();

    if (negocioId == null) {
      throw ArgumentError('Debes indicar el negocio para eliminar una venta.');
    }

    return db.transaction((txn) async {
      final ventas = await txn.query(
        tableName,
        where: 'venta_id = ? AND venta_negocio_id = ?',
        whereArgs: [id, negocioId],
        limit: 1,
      );

      if (ventas.isEmpty) return 0;

      // No permitir borrar ventas que tengan créditos o pagos asociados.
      final creditos = await txn.query(
        'creditos',
        columns: ['cred_id'],
        where: 'cred_venta_id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (creditos.isNotEmpty) {
        throw StateError(
          'No se puede eliminar una venta con crédito asociado.',
        );
      }

      throw StateError(
        'La eliminación de ventas requiere primero revertir inventario y movimientos financieros.',
      );
    });
  }
}
