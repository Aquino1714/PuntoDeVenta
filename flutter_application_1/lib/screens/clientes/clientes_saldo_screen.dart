import 'package:material_ui/material_ui.dart';

import '../../models/cliente.dart' as modelo;
import '../../repositories/cliente_repository.dart';
import '../../utils/navigation.dart';
import '../../widgets/widgets.dart';
import '../empleados/empleados_screen.dart';
import '../../formularios/nuevo_cliente_screen.dart';

class ClientesSaldoScreen extends StatefulWidget {
  const ClientesSaldoScreen({super.key});

  @override
  State<ClientesSaldoScreen> createState() => _ClientesSaldoScreenState();
}

class _ClientesSaldoScreenState extends State<ClientesSaldoScreen> {
  final _repository = ClienteRepository();

  String _q = '';
  int _tab = 0;
  bool _cargando = true;
  double _saldoTotal = 0;

  List<_ClienteConSaldo> _clientes = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);

    try {
      final clientes = await _repository.listar();
      final resultado = <_ClienteConSaldo>[];

      for (final cliente in clientes) {
        final saldo = await _repository.obtenerSaldoCliente(cliente.clienteId!);
        resultado.add(_ClienteConSaldo(cliente, saldo));
      }

      final total = await _repository.obtenerSaldoTotalClientes();

      if (!mounted) return;

      setState(() {
        _clientes = resultado;
        _saldoTotal = total;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudieron cargar los clientes: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtrados = _clientes.where((item) {
      final cliente = item.cliente;
      final nombre = cliente.nombreCompleto.toLowerCase();
      final telefono = (cliente.clienteTelefono ?? '').toLowerCase();

      if (!nombre.contains(_q.toLowerCase()) &&
          !telefono.contains(_q.toLowerCase())) {
        return false;
      }

      if (_tab == 1 && item.saldo <= 0.01) return false;
      if (_tab == 2 && item.saldo > 0.01) return false;

      return true;
    }).toList();

    return AppScaffold(
      subTabs: const ['Empleados', 'Clientes'],
      subIndex: 1,
      onSubTap: (i) {
        if (i == 0) {
          goReplace(context, const EmpleadosScreen());
        }
      },
      child: ScreenBody(
        children: [
          const AppHeader(
            title: 'Clientes',
            subtitle: 'Cuentas por cobrar',
            back: true,
          ),
          DarkAmount(label: 'Saldo por cobrar', amount: money(_saldoTotal)),
          SearchBox(
            'Buscar por nombre o teléfono',
            onChanged: (v) => setState(() => _q = v),
          ),
          PrimaryButton(
            'Agregar cliente',
            icon: Icons.add,
            onPressed: () async {
              final resultado = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const NuevoClienteScreen()),
              );
              if (resultado == true) _cargar();
            },
          ),
          PillTabs(
            const ['Todos', 'Con saldo', 'Al corriente'],
            selected: _tab,
            onSelected: (i) => setState(() => _tab = i),
          ),
          if (_cargando)
            const Center(child: CircularProgressIndicator())
          else if (filtrados.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Sin resultados',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            for (final item in filtrados)
              PersonTile(
                item.cliente.nombreCompleto,
                item.saldo > 0.01
                    ? 'Tiene crédito pendiente'
                    : 'Sin saldo pendiente',
                trailing: money(item.saldo),
                trailingSub: 'Saldo',
                onTap: () => openCliente(context, item.cliente),
              ),
        ],
      ),
    );
  }
}

class _ClienteConSaldo {
  final modelo.Cliente cliente;
  final double saldo;

  const _ClienteConSaldo(this.cliente, this.saldo);
}

String money(num value) => '\$${value.toStringAsFixed(2)}';
