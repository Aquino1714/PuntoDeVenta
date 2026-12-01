import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../colors/colors.dart';
import '../widgets/sheet_handle.dart';
import '../widgets/selectores.dart';
import '../data/data.dart' show Cliente;
import '../screens/inventario/inventario.dart' show Producto;

class NewSaleSheet extends StatefulWidget {
  const NewSaleSheet({super.key});

  @override
  State<NewSaleSheet> createState() => _NewSaleSheetState();
}

class _NewSaleSheetState extends State<NewSaleSheet> {
  final List<_LineaVenta> _lineas = [];
  final List<_LineaVenta> _descartadas = [];

  Cliente? _cliente;
  String _metodoPago = 'efectivo';
  String _creditoPlazo = '15_dias';

  final DateTime _fecha = DateTime.now();
  final TextEditingController _descuentoCtrl = TextEditingController();

  @override
  void dispose() {
    _descuentoCtrl.dispose();

    for (final l in _lineas) {
      l.dispose();
    }

    for (final l in _descartadas) {
      l.dispose();
    }

    super.dispose();
  }

  double get _subtotal => _lineas.fold<double>(0, (s, l) => s + l.subtotal);

  int get _piezas => _lineas.fold<int>(0, (s, l) => s + l.cantidad);

  double get _descuento => double.tryParse(_descuentoCtrl.text) ?? 0;

  double get _total =>
      (_subtotal - _descuento).clamp(0, double.infinity).toDouble();

  String get _fechaTexto {
    final d = _fecha.day.toString().padLeft(2, '0');
    final m = _fecha.month.toString().padLeft(2, '0');
    return '$d/$m/${_fecha.year}';
  }

  Future<void> _searchProduct() async {
    final elegido = await elegirProducto(context);

    if (elegido == null || !mounted) return;

    setState(() {
      final i = _lineas.indexWhere((l) => l.producto.id == elegido.id);

      if (i >= 0) {
        _lineas[i].setCantidad(_lineas[i].cantidad + 1);
      } else {
        _lineas.add(_LineaVenta(elegido));
      }
    });
  }

  Future<void> _searchClient() async {
    final elegido = await elegirCliente(context);

    if (elegido == null || !mounted) return;

    setState(() => _cliente = elegido);
  }

  void _confirm() {
    if (_lineas.isEmpty) {
      _aviso('Agrega al menos un producto.');
      return;
    }

    if (_lineas.any((l) => l.producto.id == null)) {
      _aviso('Uno de los productos no tiene un ID válido.');
      return;
    }

    if (_lineas.any((l) => l.cantidad <= 0)) {
      _aviso('Todas las cantidades deben ser mayores a cero.');
      return;
    }

    if (_descuento < 0 || _descuento >= _subtotal) {
      if (_descuento > 0) {
        _aviso('El descuento debe ser menor que el subtotal.');
        return;
      }
    }

    if (_metodoPago == 'credito' && _cliente == null) {
      _aviso('Selecciona un cliente para vender a crédito.');
      return;
    }

    if (_total <= 0) {
      _aviso('El total de la venta debe ser mayor a cero.');
      return;
    }

    Navigator.pop(context, {
      'articulos': [
        for (final l in _lineas)
          {
            'productoId': l.producto.id!,
            'producto': l.producto.nombre,
            'cantidad': l.cantidad,
            'precioUnitario': l.precioUnitario,
            'subtotal': l.subtotal,
          },
      ],
      'producto': _lineas.map((l) => l.producto.nombre).join(', '),
      'cantidad': _piezas,
      'subtotal': _subtotal,
      'descuento': _descuento,
      'total': _total,
      'fecha': _fecha.toIso8601String(),
      'clienteId': _cliente?.id,
      'cliente': _cliente?.fullName,
      'metodoPago': _metodoPago,
      'creditoPlazo': _creditoPlazo,
    });
  }

  void _aviso(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Widget _outlinedPill(String label, VoidCallback onPressed) {
    return SizedBox(
      height: 58,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Colors.white, width: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(33),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _circleButton(
    IconData icon,
    VoidCallback onTap, {
    double size = 58,
    double iconSize = 34,
    double borderWidth = 3,
  }) {
    return Material(
      color: Colors.transparent,
      shape: CircleBorder(
        side: BorderSide(color: Colors.white, width: borderWidth),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: Colors.white, size: iconSize),
        ),
      ),
    );
  }

  Widget _lineaCard(int i) {
    final l = _lineas[i];

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white, width: 2),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.producto.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Quitar producto',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 36,
                    height: 36,
                  ),
                  icon: const Icon(Icons.close, color: Colors.white, size: 24),
                  onPressed: () {
                    setState(() {
                      _descartadas.add(_lineas.removeAt(i));
                    });
                  },
                ),
              ],
            ),
            Text(
              '\$${l.precioUnitario.toStringAsFixed(2)} c/u',
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  _circleButton(
                    Icons.remove,
                    () {
                      if (l.cantidad > 1) {
                        setState(() {
                          l.setCantidad(l.cantidad - 1);
                        });
                      }
                    },
                    size: 40,
                    iconSize: 24,
                    borderWidth: 2,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 96,
                    height: 40,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: l.ctrl,
                            focusNode: l.focus,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.right,
                            textAlignVertical: TextAlignVertical.center,
                            cursorColor: Colors.white,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            onTap: () {
                              l.ctrl.selection = TextSelection(
                                baseOffset: 0,
                                extentOffset: l.ctrl.text.length,
                              );
                            },
                            onChanged: (t) {
                              final n = int.tryParse(t);

                              if (n != null && n > 0) {
                                setState(() => l.cantidad = n);
                              }
                            },
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            decoration: const InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: EdgeInsets.only(
                                left: 8,
                                right: 2,
                              ),
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.only(right: 12),
                          child: Text(
                            'pz',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _circleButton(
                    Icons.add,
                    () => setState(() => l.setCantidad(l.cantidad + 1)),
                    size: 40,
                    iconSize: 24,
                    borderWidth: 2,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '\$${l.subtotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _descuentoField() {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(33)),
      borderSide: BorderSide(color: Colors.white, width: 3),
    );

    return SizedBox(
      height: 58,
      child: TextField(
        controller: _descuentoCtrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
        ],
        onChanged: (_) => setState(() {}),
        cursorColor: Colors.white,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        decoration: const InputDecoration(
          labelText: 'Agregar descuento',
          labelStyle: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          floatingLabelStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          prefixText: '\$ ',
          prefixStyle: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          contentPadding: EdgeInsets.symmetric(horizontal: 24),
          enabledBorder: border,
          focusedBorder: border,
        ),
      ),
    );
  }

  Widget _selectorPago() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Método de pago',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _metodoPago,
          dropdownColor: AppColors.primary,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(25)),
              borderSide: BorderSide(color: Colors.white, width: 2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(25)),
              borderSide: BorderSide(color: Colors.white, width: 2),
            ),
          ),
          items: const [
            DropdownMenuItem(value: 'efectivo', child: Text('Efectivo')),
            DropdownMenuItem(
              value: 'transferencia',
              child: Text('Transferencia'),
            ),
            DropdownMenuItem(value: 'credito', child: Text('Crédito')),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() => _metodoPago = value);
            }
          },
        ),
        if (_metodoPago == 'credito') ...[
          const SizedBox(height: 14),
          const Text(
            'Plazo del crédito',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _creditoPlazo,
            dropdownColor: AppColors.primary,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(25)),
                borderSide: BorderSide(color: Colors.white, width: 2),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(25)),
                borderSide: BorderSide(color: Colors.white, width: 2),
              ),
            ),
            items: const [
              DropdownMenuItem(value: '15_dias', child: Text('15 días')),
              DropdownMenuItem(value: '1_mes', child: Text('1 mes')),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _creditoPlazo = value);
              }
            },
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;

    final maxHeight = media.size.height - keyboard - media.padding.top;

    final sheetHeight = (media.size.height * 0.85)
        .clamp(0.0, maxHeight)
        .toDouble();

    return SheetDragScope(
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: Container(
          height: sheetHeight,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.vertical(top: Radius.circular(33)),
          ),
          child: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SheetHandle(),
                        const Text(
                          '+ Nueva venta',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(height: 1.5, color: Colors.white),
                        const SizedBox(height: 24),

                        _outlinedPill(
                          _lineas.isEmpty
                              ? 'Buscar producto'
                              : '+ Agregar otro producto',
                          _searchProduct,
                        ),

                        if (_lineas.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          for (var i = 0; i < _lineas.length; i++)
                            _lineaCard(i),
                        ],

                        const SizedBox(height: 12),
                        _outlinedPill(
                          _cliente?.fullName ?? 'Buscar cliente',
                          _searchClient,
                        ),

                        const SizedBox(height: 20),

                        _selectorPago(),

                        const SizedBox(height: 20),
                        _descuentoField(),

                        const SizedBox(height: 20),

                        Text(
                          'Fecha: $_fechaTexto',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),

                        const Spacer(),
                        const SizedBox(height: 24),

                        if (_descuento > 0) ...[
                          Text(
                            'Subtotal: \$${_subtotal.toStringAsFixed(2)}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Descuento: -\$${_descuento.toStringAsFixed(2)}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],

                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '\$ ${_total.toStringAsFixed(2)}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        SizedBox(
                          height: 66,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(33),
                              ),
                            ),
                            onPressed: _confirm,
                            child: const Text(
                              'Confirmar venta',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LineaVenta {
  final Producto producto;
  int cantidad;

  final TextEditingController ctrl;
  final FocusNode focus = FocusNode();

  _LineaVenta(this.producto, [this.cantidad = 1])
    : ctrl = TextEditingController(text: '$cantidad') {
    focus.addListener(() {
      if (!focus.hasFocus) {
        ctrl.text = '$cantidad';
      }
    });
  }

  void setCantidad(int n) {
    cantidad = n;
    ctrl.text = '$n';
  }

  void dispose() {
    ctrl.dispose();
    focus.dispose();
  }

  double get precioUnitario => producto.precioVenta;

  double get subtotal => precioUnitario * cantidad;
}
