import 'package:material_ui/material_ui.dart';

import '../database/sesion_usuario.dart';
import '../models/cliente.dart' as modelo;
import '../repositories/cliente_repository.dart';
import '../utils/validators.dart';
import '../widgets/widgets.dart';

class NuevoClienteScreen extends StatefulWidget {
  final modelo.Cliente? editar;

  const NuevoClienteScreen({super.key, this.editar});

  @override
  State<NuevoClienteScreen> createState() => _NuevoClienteScreenState();
}

class _NuevoClienteScreenState extends State<NuevoClienteScreen> {
  final _form = GlobalKey<FormState>();
  final _repository = ClienteRepository();

  late final TextEditingController _nombre;
  late final TextEditingController _apP;
  late final TextEditingController _apM;
  late final TextEditingController _telefono;
  late final TextEditingController _correo;
  late final TextEditingController _direccion;

  late int _tipo;
  bool _guardando = false;

  modelo.Cliente? get _cliente => widget.editar;

  @override
  void initState() {
    super.initState();
    final c = _cliente;

    _nombre = TextEditingController(text: c?.clienteNombre ?? '');
    _apP = TextEditingController(text: c?.clienteApellidoPaterno ?? '');
    _apM = TextEditingController(text: c?.clienteApellidoMaterno ?? '');
    _telefono = TextEditingController(text: c?.clienteTelefono ?? '');
    _correo = TextEditingController(text: c?.clienteCorreo ?? '');
    _direccion = TextEditingController(text: c?.clienteDireccion ?? '');

    _tipo = c?.clienteTipoPagoHabitual == 'Crédito' ? 1 : 0;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _apP.dispose();
    _apM.dispose();
    _telefono.dispose();
    _correo.dispose();
    _direccion.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando || !_form.currentState!.validate()) return;

    final negocioId = SesionUsuario.negocioId;
    if (negocioId == null || negocioId <= 0) {
      _mensaje('No hay un negocio seleccionado.');
      return;
    }

    final cliente = modelo.Cliente(
      clienteId: _cliente?.clienteId,
      clienteNegocioId: negocioId,
      clienteNombre: _nombre.text.trim(),
      clienteApellidoPaterno: _apP.text.trim(),
      clienteApellidoMaterno: _apM.text.trim(),
      clienteTelefono: _telefono.text.trim(),
      clienteCorreo: _correo.text.trim(),
      clienteDireccion: _direccion.text.trim(),
      clienteTipoPagoHabitual: _tipo == 1 ? 'Crédito' : 'Contado',
      clienteActivo: _cliente?.clienteActivo ?? true,
    );

    setState(() => _guardando = true);

    try {
      if (_cliente == null) {
        await _repository.registrar(cliente);
      } else {
        await _repository.actualizar(cliente);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      _mensaje(
        e is StateError
            ? e.message.toString()
            : 'No se pudo guardar el cliente: $e',
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _mensaje(String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    final editando = _cliente != null;

    return AppScaffold(
      child: ScreenBody(
        children: [
          AppHeader(
            title: editando ? 'Editar cliente' : 'Nuevo cliente',
            subtitle: 'Registra un cliente en tu negocio',
            back: true,
          ),
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Datos del cliente'),
                LabeledField(
                  'Nombre *',
                  'Ana',
                  controller: _nombre,
                  validator: V.nombre,
                ),
                FieldRow(
                  LabeledField(
                    'Apellido paterno *',
                    'López',
                    controller: _apP,
                    validator: V.nombre,
                  ),
                  LabeledField(
                    'Apellido materno',
                    'Martínez',
                    controller: _apM,
                  ),
                ),
                LabeledField(
                  'Teléfono * (10 dígitos)',
                  '5512345678',
                  controller: _telefono,
                  validator: V.telefono,
                  keyboardType: TextInputType.phone,
                  inputFormatters: V.phoneFormatters,
                ),
                LabeledField(
                  'Correo electrónico *',
                  'correo@ejemplo.com',
                  controller: _correo,
                  validator: V.correo,
                  keyboardType: TextInputType.emailAddress,
                  inputFormatters: V.noSpaces,
                ),
                LabeledField(
                  'Dirección',
                  'Calle, número y colonia',
                  controller: _direccion,
                ),
                const SectionTitle('Condiciones habituales de pago'),
                Segmented(
                  'Tipo de pago habitual',
                  const ['Contado', 'Crédito'],
                  selected: _tipo,
                  onChanged: (i) => setState(() => _tipo = i),
                ),
                const SizedBox(height: 8),
                const Text(
                  'El plazo y el saldo se registran en cada venta a crédito.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  _guardando
                      ? 'Guardando...'
                      : editando
                      ? 'Guardar cambios'
                      : 'Guardar cliente',
                  onPressed: _guardando ? null : _guardar,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
