import 'package:material_ui/material_ui.dart';

import '../models/cliente.dart' as modelo;
import '../repositories/cliente_repository.dart';
import '../utils/validators.dart';
import '../widgets/widgets.dart';

class RegistrarAbonoScreen extends StatefulWidget {
  final modelo.Cliente cliente;
  final int creditoId;

  const RegistrarAbonoScreen({
    super.key,
    required this.cliente,
    required this.creditoId,
  });

  @override
  State<RegistrarAbonoScreen> createState() => _RegistrarAbonoScreenState();
}

class _RegistrarAbonoScreenState extends State<RegistrarAbonoScreen> {
  final _form = GlobalKey<FormState>();
  final _monto = TextEditingController();
  final _referencia = TextEditingController();
  final _repository = ClienteRepository();

  int _metodo = 0;
  bool _guardando = false;
  double _saldo = 0;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarSaldo();
  }

  Future<void> _cargarSaldo() async {
    try {
      final creditos = await _repository.obtenerCreditos(
        widget.cliente.clienteId!,
      );

      final credito = creditos.where(
        (item) => item['cred_id'] == widget.creditoId,
      );

      if (credito.isEmpty) {
        throw StateError('No se encontró el crédito.');
      }

      if (!mounted) return;

      setState(() {
        _saldo = (credito.first['saldo_pendiente'] as num).toDouble();
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al consultar el crédito: $e')),
      );
    }
  }

  @override
  void dispose() {
    _monto.dispose();
    _referencia.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    if (_cargando || _guardando) return;

    if (!_form.currentState!.validate()) return;

    final monto = double.parse(_monto.text.trim());

    setState(() => _guardando = true);

    try {
      await _repository.registrarAbono(
        creditoId: widget.creditoId,
        monto: monto,
        metodo: _metodo == 0 ? 'efectivo' : 'transferencia',
        referencia: _referencia.text.trim().isEmpty
            ? null
            : _referencia.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Abono registrado correctamente.')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() => _guardando = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo registrar el abono: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final monto = double.tryParse(_monto.text.trim()) ?? 0;
    final nuevoSaldo = (_saldo - monto).clamp(0.0, double.infinity);

    return AppScaffold(
      child: ScreenBody(
        children: [
          AppHeader(
            title: 'Registrar abono',
            subtitle:
                'Crédito #${widget.creditoId} · ${widget.cliente.nombreCompleto}',
            back: true,
          ),
          if (_cargando)
            const Center(child: CircularProgressIndicator())
          else ...[
            DarkAmount(label: 'Saldo pendiente', amount: money(_saldo)),
            Form(
              key: _form,
              child: Column(
                children: [
                  LabeledField(
                    'Monto del abono *',
                    '0.00',
                    highlight: true,
                    controller: _monto,
                    validator: (v) => V.monto(v, max: _saldo),
                    prefixText: '\$ ',
                    inputFormatters: V.amountFormatters,
                    onChanged: (_) => setState(() {}),
                  ),
                  Segmented(
                    'Método de pago',
                    const ['Efectivo', 'Transferencia'],
                    selected: _metodo,
                    onChanged: (i) => setState(() => _metodo = i),
                  ),
                  LabeledField(
                    'Referencia',
                    'Opcional',
                    controller: _referencia,
                  ),
                ],
              ),
            ),
            const SectionTitle('Resumen'),
            InfoBox(
              children: [
                InfoRow('Saldo anterior', money(_saldo)),
                InfoRow('Abono', money(monto)),
                InfoRow('Nuevo saldo', money(nuevoSaldo), bold: true),
              ],
            ),
            const SizedBox(height: 10),
            PrimaryButton(
              _guardando ? 'Registrando...' : 'Confirmar abono',
              onPressed: _guardando ? null : _confirmar,
            ),
          ],
        ],
      ),
    );
  }
}

String money(num value) => '\$${value.toStringAsFixed(2)}';
