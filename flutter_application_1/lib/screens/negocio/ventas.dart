
import 'package:material_ui/material_ui.dart';

import '../../colors/colors.dart';
import '../../database/database_helper.dart';
import '../../database/sesion_usuario.dart';
import '../../models/venta.dart';
import '../../models/venta_detalle.dart';
import '../../repositories/venta_repository.dart';
import '../../widgets/barra_navegacion.dart';
import '../../formularios/nueva_venta_sheet.dart';

class VentasScreen extends StatefulWidget {
  final String businessName;

  const VentasScreen({super.key, this.businessName = 'Nombre del negocio'});

  @override
  State<VentasScreen> createState() => _VentasScreenState();
}

enum _Period { dia, semana, mes }

class _VentasScreenState extends State<VentasScreen> {
  final VentaRepository _repository = VentaRepository(
    getDatabase: abrirBaseDeDatos,
  );

  _Period _period = _Period.dia;
  List<Sale> _ventas = [];
  bool _cargando = true;
  bool _guardando = false;
  int _navIndex = 1;

  @override
  void initState() {
    super.initState();
    _cargarVentas();
  }

  Future<void> _cargarVentas() async {
    final negocioId = SesionUsuario.negocioId;

    if (negocioId == null) {
      if (mounted) {
        setState(() {
          _ventas = [];
          _cargando = false;
        });
      }
      return;
    }

    try {
      final db = await abrirBaseDeDatos();
      final ventasDb = await _repository.getAll(negocioId: negocioId);
      final resultado = <Sale>[];

      for (final venta in ventasDb) {
        final ventaId = venta.ventaId;
        if (ventaId == null) continue;

        final detallesDb = await db.query(
          'venta_detalle',
          where: 'venta_det_venta_id = ?',
          whereArgs: [ventaId],
        );

        final articulos = <SaleItem>[];

        for (final fila in detallesDb) {
          final detalle = VentaDetalle.fromMap(fila);
          final productos = await db.query(
            'productos',
            columns: ['prod_nombre'],
            where: 'prod_id = ? AND prod_negocio_id = ?',
            whereArgs: [detalle.ventaDetProductoId, negocioId],
            limit: 1,
          );

          final nombre = productos.isNotEmpty
              ? productos.first['prod_nombre']?.toString() ?? 'Producto'
              : 'Producto eliminado';

          articulos.add(
            SaleItem(
              product: nombre,
              quantity: detalle.ventaDetCantidad,
              unitPrice: detalle.ventaDetPrecioUnitario,
            ),
          );
        }

        String clienteNombre = 'Venta sin cliente';

        if (venta.ventaClienteId != null) {
          final clientes = await db.query(
            'clientes',
            where: 'cliente_id = ? AND cliente_negocio_id = ?',
            whereArgs: [venta.ventaClienteId, negocioId],
            limit: 1,
          );

          if (clientes.isNotEmpty) {
            final cliente = clientes.first;
            clienteNombre = [
              cliente['cliente_nombre'],
              cliente['cliente_apellido_paterno'],
              cliente['cliente_apellido_materno'],
            ]
                .where(
                  (parte) =>
                      parte != null && parte.toString().trim().isNotEmpty,
                )
                .join(' ');
          }
        }

        resultado.add(
          Sale(
            title: 'Venta #$ventaId',
            date: DateTime.tryParse(venta.ventaFecha) ?? DateTime.now(),
            items: articulos,
            discount: venta.ventaDescuento,
            paymentMethod: _metodoLegible(venta.ventaMetodoPago),
            clientName: clienteNombre,
          ),
        );
      }

      if (!mounted) return;

      setState(() {
        _ventas = resultado;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _cargando = false);
      _aviso('No se pudo cargar el historial: $e');
    }
  }

  String _metodoLegible(String metodo) {
    switch (metodo.toLowerCase()) {
      case 'efectivo':
        return 'Efectivo';
      case 'transferencia':
        return 'Transferencia';
      case 'credito':
        return 'Crédito';
      default:
        return metodo;
    }
  }

  String _periodLabel(_Period period) {
    switch (period) {
      case _Period.dia:
        return 'Día';
      case _Period.semana:
        return 'Semana';
      case _Period.mes:
        return 'Mes';
    }
  }

  bool _inPeriod(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);

    switch (_period) {
      case _Period.dia:
        return day == today;
      case _Period.semana:
        return !day.isBefore(today.subtract(const Duration(days: 6))) &&
            !day.isAfter(today);
      case _Period.mes:
        return date.year == now.year && date.month == now.month;
    }
  }

  List<Sale> get _filtered =>
      _ventas.where((venta) => _inPeriod(venta.date)).toList();

  void _aviso(String mensaje) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  void _openSale(Sale sale) {
    showDialog<void>(
      context: context,
      builder: (_) => _SaleDetailDialog(sale: sale),
    );
  }

  Future<void> _newSale() async {
    if (_guardando) return;

    debugPrint('[VENTA] Iniciando registro');

    if (SesionUsuario.negocioId == null) {
      _aviso('No hay un negocio seleccionado.');
      return;
    }

    final sale = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const NewSaleSheet(),
    );

    debugPrint('[VENTA] Resultado del formulario: $sale');

    if (!mounted) return;

    if (sale == null) {
      debugPrint('[VENTA] El formulario devolvió NULL');
      _aviso('No se recibieron los datos de la venta.');
      return;
    }

    setState(() => _guardando = true);

    try {
      final negocioId = SesionUsuario.negocioId;
      if (negocioId == null) {
        throw StateError('No hay un negocio seleccionado.');
      }

      final articulosRaw = sale['articulos'] as List? ?? [];

      debugPrint('[VENTA] Artículos: ${articulosRaw.length}');

      final detalles = articulosRaw.map((articulo) {
        final item = Map<String, dynamic>.from(articulo as Map);

        return VentaDetalle(
          ventaDetVentaId: 0,
          ventaDetProductoId: (item['productoId'] as num).toInt(),
          ventaDetVarianteId: null,
          ventaDetCantidad: (item['cantidad'] as num).toInt(),
          ventaDetPrecioUnitario:
              (item['precioUnitario'] as num).toDouble(),
          ventaDetSubtotal: (item['subtotal'] as num).toDouble(),
        );
      }).toList();

      final metodo = sale['metodoPago'] as String? ?? 'efectivo';
      final total = (sale['total'] as num).toDouble();
      final descuento = (sale['descuento'] as num?)?.toDouble() ?? 0;
      final fecha =
          sale['fecha']?.toString() ?? DateTime.now().toIso8601String();

      final clienteId = sale['clienteId'] == null
          ? null
          : (sale['clienteId'] as num).toInt();

      final venta = Venta(
        ventaNegocioId: negocioId,
        ventaClienteId: clienteId,
        ventaFecha: fecha,
        ventaTotal: total,
        ventaDescuento: descuento,
        ventaMetodoPago: metodo,
        ventaMontoPagado: metodo == 'credito' ? 0 : total,
      );

      debugPrint(
        '[VENTA] Enviando al repositorio: total=$total, método=$metodo',
      );

      final ventaId = await _repository.registrarVentaConDetalles(
        venta: venta,
        detalles: detalles,
        creditoPlazo: sale['creditoPlazo'] as String? ?? '15_dias',
      );

      debugPrint('[VENTA] Venta guardada. ID: $ventaId');

      await _cargarVentas();

      if (!mounted) return;

      _aviso(
        metodo == 'credito'
            ? 'Venta a crédito registrada correctamente.'
            : 'Venta registrada correctamente.',
      );
    } catch (e, stack) {
      debugPrint('[VENTA] ERROR: $e');
      debugPrintStack(stackTrace: stack);

      _aviso('No se pudo registrar la venta: $e');
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  void _onNavTap(int index) {
    setState(() => _navIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final ventas = _filtered;

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavBar(
        currentIndex: _navIndex,
        onTap: _onNavTap,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Stack(
                alignment: Alignment.topCenter,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Material(
                      color: AppColors.primary,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.maybePop(context),
                        child: const SizedBox(
                          width: 50,
                          height: 50,
                          child: Icon(
                            Icons.keyboard_return,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 58, right: 58),
                    child: Column(
                      children: [
                        Text(
                          widget.businessName,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Ventas',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Text(
                    'Historial de ventas por:',
                    style: TextStyle(fontSize: 18, color: AppColors.muted),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<_Period>(
                    initialValue: _period,
                    onSelected: (period) {
                      setState(() => _period = period);
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    itemBuilder: (_) => [
                      for (final period in _Period.values)
                        PopupMenuItem(
                          value: period,
                          child: Text(
                            _periodLabel(period),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _periodLabel(_period),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                        const Icon(
                          Icons.arrow_drop_down,
                          color: AppColors.text,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _cargando
                    ? const Center(child: CircularProgressIndicator())
                    : ventas.isEmpty
                        ? Center(
                            child: Text(
                              _ventas.isEmpty
                                  ? 'No hay ventas registradas'
                                  : 'No hay ventas en este periodo',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                color: AppColors.text,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.zero,
                            itemCount: ventas.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, index) => _SaleTile(
                              title: ventas[index].title,
                              onTap: () => _openSale(ventas[index]),
                            ),
                          ),
              ),
              const SizedBox(height: 12),
              Container(height: 3, color: AppColors.primary),
              const SizedBox(height: 16),
              SizedBox(
                height: 66,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(33),
                    ),
                  ),
                  onPressed: _guardando
                      ? null
                      : () {
                          debugPrint(
                            '=== BOTON NUEVA VENTA PRESIONADO ===',
                          );
                          _newSale();
                        },
                  child: Text(
                    _guardando ? 'Guardando venta...' : '+ Nueva venta',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class SaleItem {
  final String product;
  final int quantity;
  final double unitPrice;

  const SaleItem({
    required this.product,
    this.quantity = 1,
    this.unitPrice = 0,
  });

  double get subtotal => unitPrice * quantity;
}

class Sale {
  final String title;
  final DateTime date;
  final List<SaleItem> items;
  final double discount;
  final String paymentMethod;
  final String clientName;
  final ImageProvider? photo;

  const Sale({
    required this.title,
    required this.date,
    this.items = const [],
    this.discount = 0,
    this.paymentMethod = 'Efectivo',
    this.clientName = 'Venta sin cliente',
    this.photo,
  });

  double get subtotal =>
      items.fold<double>(0, (total, item) => total + item.subtotal);

  double get total =>
      (subtotal - discount).clamp(0, double.infinity).toDouble();
}

class _SaleTile extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const _SaleTile({required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 66,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(33),
          ),
        ),
        onPressed: onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 44),
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Align(
              alignment: Alignment.centerRight,
              child: Icon(Icons.arrow_forward, color: Colors.white, size: 34),
            ),
          ],
        ),
      ),
    );
  }
}

class _SaleDetailDialog extends StatelessWidget {
  final Sale sale;

  const _SaleDetailDialog({required this.sale});

  String _formatFecha(DateTime date) {
    final year = (date.year % 100).toString().padLeft(2, '0');
    return '${date.day}/${date.month}/$year';
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        '$label $value',
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _itemLine(SaleItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.quantity}pz  ${item.product}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '\$${item.subtotal.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          Text(
            '\$${item.unitPrice.toStringAsFixed(2)} c/u',
            style: const TextStyle(fontSize: 13, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(30),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Detalles de la venta:',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                sale.title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, color: Colors.white70),
              ),
              const SizedBox(height: 16),
              if (sale.items.length <= 1)
                _line(
                  'Producto:',
                  sale.items.isEmpty
                      ? 'Sin especificar'
                      : sale.items.first.product,
                )
              else
                _line('Productos:', '${sale.items.length}'),
              Container(
                height: 120,
                margin: const EdgeInsets.symmetric(vertical: 8),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: sale.photo != null
                    ? Image(image: sale.photo!, fit: BoxFit.cover)
                    : const Center(
                        child: Text(
                          'FOTO\n(OPCIONAL)',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 8),
              if (sale.items.length <= 1) ...[
                _line(
                  'Cantidad:',
                  '${sale.items.isEmpty ? 1 : sale.items.first.quantity}pz',
                ),
                _line(
                  'Precio unitario:',
                  '\$${(sale.items.isEmpty ? 0 : sale.items.first.unitPrice).toStringAsFixed(2)}',
                ),
              ] else
                for (final item in sale.items) _itemLine(item),
              if (sale.discount > 0 || sale.items.length > 1)
                _line('Subtotal:', '\$${sale.subtotal.toStringAsFixed(2)}'),
              if (sale.discount > 0)
                _line('Descuento:', '-\$${sale.discount.toStringAsFixed(2)}'),
              _line('Fecha:', _formatFecha(sale.date)),
              _line('Método del pago:', sale.paymentMethod),
              _line('Cliente:', sale.clientName),
              const SizedBox(height: 28),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '\$ ${sale.total.toStringAsFixed(2)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
