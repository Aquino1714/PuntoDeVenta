import 'package:material_ui/material_ui.dart';


import 'database_helper.dart';
import 'sesion_usuario.dart';

class CuentaFinanciera {
  final int id;
  final int negocioId;
  final String nombre;
  final String tipo; // 'efectivo' | 'cuenta_bancaria'
  final double saldoActual;

  const CuentaFinanciera({
    required this.id,
    required this.negocioId,
    required this.nombre,
    required this.tipo,
    required this.saldoActual,
  });

  factory CuentaFinanciera.fromMap(Map<String, Object?> map) {
    return CuentaFinanciera(
      id: (map['cuenta_id'] as num).toInt(),
      negocioId: (map['cuenta_negocio_id'] as num).toInt(),
      nombre: map['cuenta_nombre']?.toString() ?? '',
      tipo: map['cuenta_tipo']?.toString() ?? 'efectivo',
      saldoActual: (map['cuenta_saldo_actual'] as num? ?? 0).toDouble(),
    );
  }
}

class CategoriaGasto {
  final int id;
  final int negocioId;
  final String nombre;

  const CategoriaGasto({
    required this.id,
    required this.negocioId,
    required this.nombre,
  });

  factory CategoriaGasto.fromMap(Map<String, Object?> map) {
    return CategoriaGasto(
      id: (map['cat_gasto_id'] as num).toInt(),
      negocioId: (map['cat_gasto_negocio_id'] as num).toInt(),
      nombre: map['cat_gasto_nombre']?.toString() ?? '',
    );
  }
}

class MovimientoFinancieroItem {
  final int id;
  final int negocioId;
  final int? cuentaId;
  final int? categoriaGastoId;
  final String? cuentaNombre;
  final String? categoriaNombre;
  final String tipo; // 'ingreso' | 'egreso'
  final String? subtipo;
  final String concepto;
  final double monto;
  final String? metodoPago;
  final DateTime fecha;

  const MovimientoFinancieroItem({
    required this.id,
    required this.negocioId,
    this.cuentaId,
    this.categoriaGastoId,
    this.cuentaNombre,
    this.categoriaNombre,
    required this.tipo,
    this.subtipo,
    required this.concepto,
    required this.monto,
    this.metodoPago,
    required this.fecha,
  });

  bool get esIngreso => tipo.toLowerCase() == 'ingreso';
}

class EstadisticasVentas {
  final int cantidadVentas;
  final double totalVentas;
  final double totalPagado;
  final double ticketPromedio;
  final double totalNomina;

  const EstadisticasVentas({
    required this.cantidadVentas,
    required this.totalVentas,
    required this.totalPagado,
    required this.ticketPromedio,
    required this.totalNomina,
  });
}

class ResumenFinancieroPeriodo {
  final double saldoTotal;
  final double ingresos;
  final double egresos;
  final double balance;
  final EstadisticasVentas estadisticasVentas;
  final List<MovimientoFinancieroItem> movimientos;

  const ResumenFinancieroPeriodo({
    required this.saldoTotal,
    required this.ingresos,
    required this.egresos,
    required this.balance,
    required this.estadisticasVentas,
    required this.movimientos,
  });
}

class FinanzasRepository {
  static const List<String> categoriasPorDefecto = [
    'Gastos operativos',
    'Inventario',
    'Servicios',
    'Nómina',
    'Otros',
  ];

  int _resolverNegocioId(int? negocioOverride) {
    final id = negocioOverride ?? SesionUsuario.negocioId;
    if (id == null) {
      throw StateError('No hay un negocio seleccionado en la sesión.');
    }
    return id;
  }

  void _validarAdmin() {
    if (!SesionUsuario.haySesion) {
      throw StateError('No hay una sesión activa.');
    }
    if (!SesionUsuario.esAdministrador) {
      throw StateError(
        'Solo un administrador puede realizar operaciones financieras.',
      );
    }
  }

  String _formatearFechaIso(DateTime fecha) {
    final y = fecha.year.toString().padLeft(4, '0');
    final m = fecha.month.toString().padLeft(2, '0');
    final d = fecha.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  DateTime _parsearFecha(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return DateTime.now();
    }
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed != null) return parsed;

    final partes = raw.trim().split('/');
    if (partes.length == 3) {
      final d = int.tryParse(partes[0]);
      final m = int.tryParse(partes[1]);
      final y = int.tryParse(partes[2]);
      if (d != null && m != null && y != null) {
        return DateTime(y, m, d);
      }
    }
    return DateTime.now();
  }

  /// Asegura que existan cuentas base y categorías de gasto para el negocio.
  Future<void> inicializarCatalogosBase({int? negocioId}) async {
    final idNegocio = _resolverNegocioId(negocioId);
    final db = await abrirBaseDeDatos();

    await db.transaction((txn) async {
      final cuentasExistentes = await txn.query(
        'cuentas',
        columns: ['cuenta_id'],
        where: 'cuenta_negocio_id = ?',
        whereArgs: [idNegocio],
        limit: 1,
      );

      if (cuentasExistentes.isEmpty) {
        await txn.insert('cuentas', {
          'cuenta_negocio_id': idNegocio,
          'cuenta_nombre': 'Efectivo',
          'cuenta_tipo': 'efectivo',
          'cuenta_saldo_actual': 0.0,
        });
        await txn.insert('cuentas', {
          'cuenta_negocio_id': idNegocio,
          'cuenta_nombre': 'Cuenta bancaria',
          'cuenta_tipo': 'cuenta_bancaria',
          'cuenta_saldo_actual': 0.0,
        });
      }

      final catsExistentes = await txn.query(
        'categorias_gasto',
        columns: ['cat_gasto_id'],
        where: 'cat_gasto_negocio_id = ?',
        whereArgs: [idNegocio],
        limit: 1,
      );

      if (catsExistentes.isEmpty) {
        for (final nombreCat in categoriasPorDefecto) {
          await txn.insert('categorias_gasto', {
            'cat_gasto_negocio_id': idNegocio,
            'cat_gasto_nombre': nombreCat,
          });
        }
      }
    });
  }

  /// Obtiene las cuentas financieras del negocio.
  Future<List<CuentaFinanciera>> obtenerCuentas({int? negocioId}) async {
    final idNegocio = _resolverNegocioId(negocioId);
    await inicializarCatalogosBase(negocioId: idNegocio);
    final db = await abrirBaseDeDatos();

    final rows = await db.query(
      'cuentas',
      where: 'cuenta_negocio_id = ?',
      whereArgs: [idNegocio],
      orderBy: 'cuenta_id ASC',
    );

    return rows.map(CuentaFinanciera.fromMap).toList();
  }

  /// Crea una nueva cuenta financiera para el negocio.
  Future<int> agregarCuenta({
    required String nombre,
    double saldoInicial = 0,
    String tipo = 'cuenta_bancaria',
    int? negocioId,
  }) async {
    _validarAdmin();
    final idNegocio = _resolverNegocioId(negocioId);
    final nombreLimpio = nombre.trim();

    if (nombreLimpio.isEmpty) {
      throw StateError('Escribe el nombre de la cuenta.');
    }
    if (saldoInicial < 0) {
      throw StateError('El saldo inicial no puede ser negativo.');
    }

    final tipoNormalizado =
        tipo.trim().toLowerCase() == 'efectivo' ? 'efectivo' : 'cuenta_bancaria';

    final db = await abrirBaseDeDatos();

    return db.transaction((txn) async {
      final repetidas = await txn.query(
        'cuentas',
        columns: ['cuenta_id'],
        where: 'cuenta_negocio_id = ? AND LOWER(TRIM(cuenta_nombre)) = ?',
        whereArgs: [idNegocio, nombreLimpio.toLowerCase()],
        limit: 1,
      );

      if (repetidas.isNotEmpty) {
        throw StateError('Ya existe una cuenta con ese nombre.');
      }

      return txn.insert('cuentas', {
        'cuenta_negocio_id': idNegocio,
        'cuenta_nombre': nombreLimpio,
        'cuenta_tipo': tipoNormalizado,
        'cuenta_saldo_actual': saldoInicial,
      });
    });
  }

  /// Obtiene las categorías de gasto del negocio.
  Future<List<CategoriaGasto>> obtenerCategoriasGasto({int? negocioId}) async {
    final idNegocio = _resolverNegocioId(negocioId);
    await inicializarCatalogosBase(negocioId: idNegocio);
    final db = await abrirBaseDeDatos();

    final rows = await db.query(
      'categorias_gasto',
      where: 'cat_gasto_negocio_id = ?',
      whereArgs: [idNegocio],
      orderBy: 'cat_gasto_id ASC',
    );

    return rows.map(CategoriaGasto.fromMap).toList();
  }

  /// Registra un ingreso o egreso en `movimientos_financieros` y actualiza
  /// el saldo de la cuenta seleccionada en una transacción.
  Future<int> registrarMovimiento({
    required bool esIngreso,
    required String concepto,
    required double monto,
    required int cuentaId,
    String? categoriaGastoNombre,
    String? subtipo,
    String? metodoPago,
    DateTime? fecha,
    int? negocioId,
  }) async {
    _validarAdmin();
    final idNegocio = _resolverNegocioId(negocioId);
    final conceptoLimpio = concepto.trim();

    if (conceptoLimpio.isEmpty) {
      throw StateError('Escribe el concepto del movimiento.');
    }
    if (monto <= 0) {
      throw StateError('El monto debe ser mayor que cero.');
    }

    final fechaIso = _formatearFechaIso(fecha ?? DateTime.now());
    final db = await abrirBaseDeDatos();

    return db.transaction((txn) async {
      final cuentas = await txn.query(
        'cuentas',
        where: 'cuenta_id = ? AND cuenta_negocio_id = ?',
        whereArgs: [cuentaId, idNegocio],
        limit: 1,
      );

      if (cuentas.isEmpty) {
        throw StateError('La cuenta seleccionada no pertenece al negocio.');
      }

      final saldoActual =
          (cuentas.first['cuenta_saldo_actual'] as num? ?? 0).toDouble();
      final tipoCuenta = cuentas.first['cuenta_tipo']?.toString() ?? 'efectivo';

      if (!esIngreso && saldoActual < monto) {
        throw StateError('No hay saldo suficiente en esta cuenta.');
      }

      int? categoriaId;
      if (!esIngreso &&
          categoriaGastoNombre != null &&
          categoriaGastoNombre.trim().isNotEmpty) {
        final catLimpia = categoriaGastoNombre.trim();
        final existentes = await txn.query(
          'categorias_gasto',
          columns: ['cat_gasto_id'],
          where:
              'cat_gasto_negocio_id = ? AND LOWER(TRIM(cat_gasto_nombre)) = ?',
          whereArgs: [idNegocio, catLimpia.toLowerCase()],
          limit: 1,
        );

        if (existentes.isNotEmpty) {
          categoriaId = (existentes.first['cat_gasto_id'] as num).toInt();
        } else {
          categoriaId = await txn.insert('categorias_gasto', {
            'cat_gasto_negocio_id': idNegocio,
            'cat_gasto_nombre': catLimpia,
          });
        }
      }

      final nuevoSaldo = esIngreso ? saldoActual + monto : saldoActual - monto;

      await txn.update(
        'cuentas',
        {'cuenta_saldo_actual': nuevoSaldo},
        where: 'cuenta_id = ? AND cuenta_negocio_id = ?',
        whereArgs: [cuentaId, idNegocio],
      );

      return txn.insert('movimientos_financieros', {
        'mov_fin_negocio_id': idNegocio,
        'mov_fin_cuenta_id': cuentaId,
        'mov_fin_categoria_gasto_id': categoriaId,
        'mov_fin_tipo': esIngreso ? 'ingreso' : 'egreso',
        'mov_fin_subtipo': subtipo ?? (esIngreso ? 'ingreso_manual' : 'egreso'),
        'mov_fin_concepto': conceptoLimpio,
        'mov_fin_monto': monto,
        'mov_fin_metodo_pago': metodoPago ?? tipoCuenta,
        'mov_fin_fecha': fechaIso,
      });
    });
  }

  /// Registra el pago de nómina de un empleado en `pagos_nomina`,
  /// genera el egreso en `movimientos_financieros` y descuenta de la cuenta.
  Future<int> registrarPagoNomina({
    required int empleadoId,
    required double monto,
    required String metodoPago, // 'efectivo' | 'transferencia'
    String? cuentaNombre,
    String? referencia,
    String? concepto,
    DateTime? fechaPago,
    int? negocioId,
  }) async {
    _validarAdmin();
    final idNegocio = _resolverNegocioId(negocioId);

    if (monto <= 0) {
      throw StateError('El monto del pago debe ser mayor que cero.');
    }

    final metodoNormalizado = metodoPago.trim().toLowerCase();
    if (!['efectivo', 'transferencia'].contains(metodoNormalizado)) {
      throw StateError('El método de pago no es válido.');
    }

    final fechaIso = _formatearFechaIso(fechaPago ?? DateTime.now());
    final db = await abrirBaseDeDatos();

    return db.transaction((txn) async {
      final empleados = await txn.query(
        'empleados',
        columns: ['empleado_id', 'empleado_nombre', 'empleado_activo'],
        where: 'empleado_id = ? AND empleado_negocio_id = ?',
        whereArgs: [empleadoId, idNegocio],
        limit: 1,
      );

      if (empleados.isEmpty) {
        throw StateError('El empleado no pertenece al negocio seleccionado.');
      }

      final nombreEmpleado =
          empleados.first['empleado_nombre']?.toString() ?? 'Empleado';

      // Buscar cuenta coincidente para descontar saldo si existe.
      int? cuentaId;
      final cuentas = await txn.query(
        'cuentas',
        where: 'cuenta_negocio_id = ?',
        whereArgs: [idNegocio],
        orderBy: 'cuenta_id ASC',
      );

      if (cuentaNombre != null && cuentaNombre.trim().isNotEmpty) {
        final objetivo = cuentaNombre.trim().toLowerCase();
        for (final c in cuentas) {
          final n = (c['cuenta_nombre']?.toString() ?? '').toLowerCase();
          if (n == objetivo || n.contains(objetivo)) {
            cuentaId = (c['cuenta_id'] as num).toInt();
            final saldo = (c['cuenta_saldo_actual'] as num? ?? 0).toDouble();
            if (saldo < monto) {
              throw StateError(
                'Saldo insuficiente en la cuenta "${c['cuenta_nombre']}".',
              );
            }
            await txn.update(
              'cuentas',
              {'cuenta_saldo_actual': saldo - monto},
              where: 'cuenta_id = ?',
              whereArgs: [cuentaId],
            );
            break;
          }
        }
      }

      if (cuentaId == null && cuentas.isNotEmpty) {
        final tipoBuscado =
            metodoNormalizado == 'transferencia' ? 'cuenta_bancaria' : 'efectivo';
        final coincidente = cuentas.cast().firstWhere(
              (c) => c['cuenta_tipo'] == tipoBuscado,
              orElse: () => cuentas.first,
            );
        cuentaId = (coincidente['cuenta_id'] as num).toInt();
        final saldo =
            (coincidente['cuenta_saldo_actual'] as num? ?? 0).toDouble();
        if (saldo < monto) {
          throw StateError(
            'Saldo insuficiente en la cuenta "${coincidente['cuenta_nombre']}".',
          );
        }
        await txn.update(
          'cuentas',
          {'cuenta_saldo_actual': saldo - monto},
          where: 'cuenta_id = ?',
          whereArgs: [cuentaId],
        );
      }

      int? catNominaId;
      final cats = await txn.query(
        'categorias_gasto',
        columns: ['cat_gasto_id'],
        where: 'cat_gasto_negocio_id = ? AND LOWER(cat_gasto_nombre) LIKE ?',
        whereArgs: [idNegocio, '%nomina%'],
        limit: 1,
      );
      if (cats.isNotEmpty) {
        catNominaId = (cats.first['cat_gasto_id'] as num).toInt();
      }

      final conceptoFinal = (concepto != null && concepto.trim().isNotEmpty)
          ? concepto.trim()
          : 'Nómina · $nombreEmpleado';

      final nominaId = await txn.insert('pagos_nomina', {
        'nomina_empleado_id': empleadoId,
        'nomina_monto_pagado': monto,
        'nomina_fecha_pago': fechaIso,
        'nomina_concepto': conceptoFinal,
        'nomina_metodo_pago': metodoNormalizado,
        'nomina_cuenta': cuentaNombre?.trim().isEmpty == true
            ? null
            : cuentaNombre?.trim(),
        'nomina_referencia':
            referencia?.trim().isEmpty == true ? null : referencia?.trim(),
      });

      await txn.insert('movimientos_financieros', {
        'mov_fin_negocio_id': idNegocio,
        'mov_fin_cuenta_id': cuentaId,
        'mov_fin_categoria_gasto_id': catNominaId,
        'mov_fin_tipo': 'egreso',
        'mov_fin_subtipo': 'nomina',
        'mov_fin_concepto': conceptoFinal,
        'mov_fin_monto': monto,
        'mov_fin_metodo_pago': metodoNormalizado,
        'mov_fin_fecha': fechaIso,
      });

      return nominaId;
    });
  }

  /// Obtiene movimientos financieros del negocio, opcionalmente filtrados por
  /// rango de fechas y tipo ('ingreso' | 'egreso').
  Future<List<MovimientoFinancieroItem>> obtenerMovimientos({
    int? negocioId,
    DateTimeRange? rango,
    String? tipo,
  }) async {
    final idNegocio = _resolverNegocioId(negocioId);
    final db = await abrirBaseDeDatos();

    final whereClauses = <String>['mf.mov_fin_negocio_id = ?'];
    final args = <Object?>[idNegocio];

    if (tipo != null && tipo.isNotEmpty && tipo != 'todos') {
      whereClauses.add('LOWER(mf.mov_fin_tipo) = ?');
      args.add(tipo.toLowerCase());
    }

    if (rango != null) {
      final inicio = _formatearFechaIso(rango.start);
      final fin = _formatearFechaIso(rango.end);
      whereClauses.add('DATE(mf.mov_fin_fecha) BETWEEN DATE(?) AND DATE(?)');
      args.addAll([inicio, fin]);
    }

    final rows = await db.rawQuery(
      '''
      SELECT
        mf.*,
        c.cuenta_nombre,
        cg.cat_gasto_nombre
      FROM movimientos_financieros mf
      LEFT JOIN cuentas c
        ON c.cuenta_id = mf.mov_fin_cuenta_id
      LEFT JOIN categorias_gasto cg
        ON cg.cat_gasto_id = mf.mov_fin_categoria_gasto_id
      WHERE ${whereClauses.join(' AND ')}
      ORDER BY DATE(mf.mov_fin_fecha) DESC, mf.mov_fin_id DESC
      ''',
      args,
    );

    return rows.map((r) {
      return MovimientoFinancieroItem(
        id: (r['mov_fin_id'] as num).toInt(),
        negocioId: (r['mov_fin_negocio_id'] as num).toInt(),
        cuentaId: (r['mov_fin_cuenta_id'] as num?)?.toInt(),
        categoriaGastoId: (r['mov_fin_categoria_gasto_id'] as num?)?.toInt(),
        cuentaNombre: r['cuenta_nombre']?.toString(),
        categoriaNombre: r['cat_gasto_nombre']?.toString(),
        tipo: r['mov_fin_tipo']?.toString() ?? 'ingreso',
        subtipo: r['mov_fin_subtipo']?.toString(),
        concepto: r['mov_fin_concepto']?.toString() ?? 'Movimiento',
        monto: (r['mov_fin_monto'] as num? ?? 0).toDouble(),
        metodoPago: r['mov_fin_metodo_pago']?.toString(),
        fecha: _parsearFecha(r['mov_fin_fecha']?.toString()),
      );
    }).toList();
  }

  /// Obtiene estadísticas de ventas y nómina para un negocio y rango de fechas.
  Future<EstadisticasVentas> obtenerEstadisticasVentas({
    int? negocioId,
    DateTimeRange? rango,
  }) async {
    final idNegocio = _resolverNegocioId(negocioId);
    final db = await abrirBaseDeDatos();

    final whereVentas = <String>['venta_negocio_id = ?'];
    final argsVentas = <Object?>[idNegocio];

    final whereNomina = <String>['e.empleado_negocio_id = ?'];
    final argsNomina = <Object?>[idNegocio];

    if (rango != null) {
      final inicio = _formatearFechaIso(rango.start);
      final fin = _formatearFechaIso(rango.end);
      whereVentas.add('DATE(venta_fecha) BETWEEN DATE(?) AND DATE(?)');
      argsVentas.addAll([inicio, fin]);

      whereNomina.add('DATE(pn.nomina_fecha_pago) BETWEEN DATE(?) AND DATE(?)');
      argsNomina.addAll([inicio, fin]);
    }

    final resVentas = await db.rawQuery(
      '''
      SELECT
        COUNT(*) AS cantidad,
        COALESCE(SUM(venta_total), 0) AS total_ventas,
        COALESCE(SUM(venta_monto_pagado), 0) AS total_pagado
      FROM ventas
      WHERE ${whereVentas.join(' AND ')}
      ''',
      argsVentas,
    );

    final resNomina = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(pn.nomina_monto_pagado), 0) AS total_nomina
      FROM pagos_nomina pn
      INNER JOIN empleados e
        ON e.empleado_id = pn.nomina_empleado_id
      WHERE ${whereNomina.join(' AND ')}
      ''',
      argsNomina,
    );

    final cantidad = (resVentas.first['cantidad'] as num? ?? 0).toInt();
    final totalVentas =
        (resVentas.first['total_ventas'] as num? ?? 0).toDouble();
    final totalPagado =
        (resVentas.first['total_pagado'] as num? ?? 0).toDouble();
    final totalNomina =
        (resNomina.first['total_nomina'] as num? ?? 0).toDouble();

    return EstadisticasVentas(
      cantidadVentas: cantidad,
      totalVentas: totalVentas,
      totalPagado: totalPagado,
      ticketPromedio: cantidad > 0 ? totalVentas / cantidad : 0.0,
      totalNomina: totalNomina,
    );
  }

  /// Calcula el resumen financiero completo (saldo total en cuentas, ingresos,
  /// egresos, balance, estadísticas de ventas y movimientos) para un periodo.
  Future<ResumenFinancieroPeriodo> obtenerResumenPeriodo({
    int? negocioId,
    DateTimeRange? rango,
    String? tipoFiltro,
  }) async {
    final idNegocio = _resolverNegocioId(negocioId);
    final cuentas = await obtenerCuentas(negocioId: idNegocio);
    final saldoTotal = cuentas.fold<double>(
      0.0,
      (acum, c) => acum + c.saldoActual,
    );

    final todosMovimientos = await obtenerMovimientos(
      negocioId: idNegocio,
      rango: rango,
    );

    final ingresos = todosMovimientos
        .where((m) => m.esIngreso)
        .fold<double>(0.0, (acum, m) => acum + m.monto);

    final egresos = todosMovimientos
        .where((m) => !m.esIngreso)
        .fold<double>(0.0, (acum, m) => acum + m.monto);

    final movimientosFiltrados = (tipoFiltro == null || tipoFiltro == 'todos')
        ? todosMovimientos
        : todosMovimientos
            .where((m) => m.tipo.toLowerCase() == tipoFiltro.toLowerCase())
            .toList();

    final statsVentas = await obtenerEstadisticasVentas(
      negocioId: idNegocio,
      rango: rango,
    );

    return ResumenFinancieroPeriodo(
      saldoTotal: saldoTotal,
      ingresos: ingresos,
      egresos: egresos,
      balance: ingresos - egresos,
      estadisticasVentas: statsVentas,
      movimientos: movimientosFiltrados,
    );
  }
}