import 'package:sqflite/sqflite.dart';
import '../models/cliente.dart';

class ClienteRepository {
  final Future<Database> Function() getDatabase;

  const ClienteRepository({required this.getDatabase});

  static const String tableName = 'clientes';

  Future<List<Cliente>> getClientes({
    int? negocioId,
    bool soloActivos = true,
  }) async {
    final db = await getDatabase();

    final whereParts = <String>[];
    final whereArgs = <Object?>[];

    if (negocioId != null) {
      whereParts.add('cliente_negocio_id = ?');
      whereArgs.add(negocioId);
    }

    if (soloActivos) {
      whereParts.add('cliente_activo = ?');
      whereArgs.add(1);
    }

    final rows = await db.query(
      tableName,
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'cliente_nombre ASC',
    );

    return rows.map(Cliente.fromMap).toList();
  }

  Future<Cliente?> getClienteById(int id) async {
    final db = await getDatabase();
    final rows = await db.query(
      tableName,
      where: 'cliente_id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return Cliente.fromMap(rows.first);
  }

  Future<int> insertCliente(Cliente cliente) async {
    final db = await getDatabase();
    return db.insert(
      tableName,
      cliente.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateCliente(Cliente cliente) async {
    final db = await getDatabase();
    return db.update(
      tableName,
      cliente.toMap(),
      where: 'cliente_id = ?',
      whereArgs: [cliente.clienteId],
    );
  }

  Future<int> deleteCliente(int id) async {
    final db = await getDatabase();
    return db.delete(
      tableName,
      where: 'cliente_id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Cliente>> getClientesConSaldo({
    int? negocioId,
    bool soloActivos = true,
  }) async {
    final db = await getDatabase();
    final clientes = await getClientes(
      negocioId: negocioId,
      soloActivos: soloActivos,
    );

    final creditosRows = await db.query('creditos');
    final pagosRows = await db.query('pagos_credito');

    final abonadoPorCredito = <int, double>{};
    for (final pago in pagosRows) {
      final credId = pago['pago_cred_id'] as int? ?? pago['cred_id'] as int?;
      final monto = (pago['pago_monto'] as num?)?.toDouble() ?? 0.0;
      if (credId != null) {
        abonadoPorCredito[credId] = (abonadoPorCredito[credId] ?? 0.0) + monto;
      }
    }

    final saldoPorCliente = <int, double>{};
    final folioPorCliente = <int, String>{};
    final plazoPorCliente = <int, String>{};

    for (final cred in creditosRows) {
      final clienteId = cred['cred_cliente_id'] as int?;
      if (clienteId == null) continue;

      final estado = cred['cred_estado'] as String? ?? 'vigente';
      if (estado == 'pagado') continue;

      final credId = cred['cred_id'] as int?;
      final ventaId = cred['cred_venta_id'] as int? ?? 0;
      final montoTotal =
          (cred['cred_monto_total'] as num?)?.toDouble() ?? 0.0;
      final abonado =
          credId != null ? (abonadoPorCredito[credId] ?? 0.0) : 0.0;
      final restante = (montoTotal - abonado).clamp(0.0, double.infinity);

      if (restante > 0) {
        saldoPorCliente[clienteId] =
            (saldoPorCliente[clienteId] ?? 0.0) + restante;
        folioPorCliente.putIfAbsent(
          clienteId,
          () => credId != null
              ? '#${credId.toString().padLeft(4, '0')}'
              : 'V-$ventaId',
        );
        final rawPlazo = cred['cred_plazo'] as String? ?? '15_dias';
        plazoPorCliente.putIfAbsent(
          clienteId,
          () => rawPlazo == '1_mes' ? '30' : '15',
        );
      }
    }

    return clientes.map((c) {
      final id = c.clienteId;
      if (id == null) return c;
      return c.copyWith(
        saldoPendiente: saldoPorCliente[id] ?? 0.0,
        folioCredito: folioPorCliente[id] ?? '',
        plazoDias: plazoPorCliente[id] ?? '15',
      );
    }).toList();
  }

  Future<double> getSaldoTotal({
    int? negocioId,
    bool soloActivos = true,
  }) async {
    final clientes = await getClientesConSaldo(
      negocioId: negocioId,
      soloActivos: soloActivos,
    );
    return clientes.fold<double>(0.0, (sum, c) => sum + c.saldo);
  }

  Future<Cliente?> getFichaCliente(int clienteId) async {
    final cliente = await getClienteById(clienteId);
    if (cliente == null) return null;

    final db = await getDatabase();

    final creditosRows = await db.query(
      'creditos',
      where: 'cred_cliente_id = ?',
      whereArgs: [clienteId],
      orderBy: 'cred_id DESC',
    );

    final pagosRows = await db.query('pagos_credito', orderBy: 'pago_id DESC');

    final creditosIds = creditosRows
        .map((r) => r['cred_id'] as int?)
        .whereType<int>()
        .toSet();

    final abonadoPorCredito = <int, double>{};
    final listaAbonos = <AbonoCliente>[];

    for (final p in pagosRows) {
      final credId = p['pago_cred_id'] as int? ?? p['cred_id'] as int?;
      if (credId == null || !creditosIds.contains(credId)) continue;

      final monto = (p['pago_monto'] as num?)?.toDouble() ?? 0.0;
      final fecha = p['pago_fecha'] as String? ?? '';
      abonadoPorCredito[credId] = (abonadoPorCredito[credId] ?? 0.0) + monto;

      listaAbonos.add(
        AbonoCliente(
          fecha: fecha,
          titulo: 'Abono crédito #${credId.toString().padLeft(4, '0')}',
          monto: monto,
        ),
      );
    }

    double saldoTotal = 0;
    double limiteTotal = 0;
    String folio = '';
    String plazo = '15';

    for (final cred in creditosRows) {
      final credId = cred['cred_id'] as int?;
      final montoTotal =
          (cred['cred_monto_total'] as num?)?.toDouble() ?? 0.0;
      final estado = cred['cred_estado'] as String? ?? 'vigente';
      limiteTotal += montoTotal;

      if (estado != 'pagado') {
        final abonado =
            credId != null ? (abonadoPorCredito[credId] ?? 0.0) : 0.0;
        final restante = (montoTotal - abonado).clamp(0.0, double.infinity);
        saldoTotal += restante;

        if (folio.isEmpty && credId != null) {
          folio = '#${credId.toString().padLeft(4, '0')}';
          final rawPlazo = cred['cred_plazo'] as String? ?? '15_dias';
          plazo = rawPlazo == '1_mes' ? '30' : '15';
        }
      }
    }

    final ventasRows = await db.query(
      'ventas',
      where: 'venta_cliente_id = ?',
      whereArgs: [clienteId],
      orderBy: 'venta_id DESC',
      limit: 5,
    );

    final comprasList = ventasRows.map((v) {
      final fecha = v['venta_fecha'] as String? ?? 'Compra';
      final total = (v['venta_total'] as num?)?.toDouble() ?? 0.0;
      return [fecha, '\$${total.toStringAsFixed(2)}'];
    }).toList();

    return cliente.copyWith(
      saldoPendiente: saldoTotal,
      limiteCredito: limiteTotal > 0 ? limiteTotal : saldoTotal,
      folioCredito: folio,
      plazoDias: plazo,
      abonos: listaAbonos,
      compras: comprasList,
    );
  }
}