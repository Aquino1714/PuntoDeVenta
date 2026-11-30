import 'package:material_ui/material_ui.dart';
import '../data/data.dart';
import '../database/finanzas_repository.dart';
import '../utils/validators.dart';
import '../widgets/widgets.dart';

class RegistrarNominaScreen extends StatefulWidget {
  final Empleado empleado;
  const RegistrarNominaScreen({super.key, required this.empleado});

  @override
  State<RegistrarNominaScreen> createState() => _RegistrarNominaScreenState();
}

class _RegistrarNominaScreenState extends State<RegistrarNominaScreen> {
  final _form = GlobalKey<FormState>();
  final _finanzasRepository = FinanzasRepository();

  late final _monto = TextEditingController(
    text: widget.empleado.salario.toStringAsFixed(2),
  );
  final _cuenta = TextEditingController();
  final _ref = TextEditingController();
  int _metodo = 0;
  bool _guardando = false;

  @override
  void dispose() {
    _monto.dispose();
    _cuenta.dispose();
    _ref.dispose();
    super.dispose();
  }

  Future<void> _registrar() async {
    if (_guardando) return;

    if (!_form.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Revisa los campos marcados en rojo')),
      );
      return;
    }

    final monto = double.parse(_monto.text.trim());
    final metodoPago = _metodo == 1 ? 'transferencia' : 'efectivo';
    final cuentaTexto = _cuenta.text.trim();
    final refTexto = _ref.text.trim();

    setState(() => _guardando = true);

    try {
      await _finanzasRepository.registrarPagoNomina(
        empleadoId: widget.empleado.id,
        monto: monto,
        metodoPago: metodoPago,
        cuentaNombre: cuentaTexto.isEmpty ? null : cuentaTexto,
        referencia: refTexto.isEmpty ? null : refTexto,
        concepto: 'Nómina · ${widget.empleado.nombre} · ${fmtDate(DateTime.now())}',
      );

      if (!mounted) return;
      saveAndBack(context, 'Pago registrado');
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      final mensaje = e
          .toString()
          .replaceFirst('Bad state: ', '')
          .replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.empleado;
    final monto = double.tryParse(_monto.text.trim()) ?? 0.0;
    final desc = e.salario > monto ? e.salario - monto : 0.0;
    final now = DateTime.now();

    return AppScaffold(
      child: ScreenBody(
        children: [
          AppHeader(title: 'Registrar nómina', subtitle: e.nombre, back: true),
          DarkAmount(
            label: 'Total a pagar · ${meses[now.month - 1]} ${now.year}',
            amount: money(e.salario),
            footer: 'Periodicidad ${e.periodicidad.toLowerCase()}',
          ),
          Form(
            key: _form,
            child: Column(
              children: [
                LabeledField(
                  'Monto del pago *',
                  '0.00',
                  highlight: true,
                  controller: _monto,
                  validator: V.monto,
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
                  _metodo == 1 ? 'Cuenta de pago *' : 'Cuenta de pago',
                  'Banorte · Cuenta principal',
                  controller: _cuenta,
                  validator: (v) => _metodo == 1
                      ? V.requerido(v, 'Indica la cuenta de pago')
                      : null,
                ),
                LabeledField('Referencia', 'Opcional', controller: _ref),
              ],
            ),
          ),
          const SectionTitle('Resumen'),
          InfoBox(
            children: [
              InfoRow('Salario base', money(e.salario)),
              InfoRow('Descuentos', money(desc)),
              InfoRow('Total a pagar', money(monto), bold: true),
            ],
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            _guardando ? 'Registrando...' : 'Registrar pago',
            onPressed: _guardando ? () {} : _registrar,
          ),
        ],
      ),
    );
  }
}