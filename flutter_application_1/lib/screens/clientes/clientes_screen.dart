import 'package:material_ui/material_ui.dart';

import '../../models/cliente.dart' as modelo;
import '../../repositories/cliente_repository.dart';
import '../../widgets/widgets.dart';
import '../empleados/empleados_screen.dart';
import '../../formularios/nuevo_cliente_screen.dart';
import 'clientes_saldo_screen.dart';

class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  final _repository = ClienteRepository();

  List<modelo.Cliente> _clientes = [];
  String _q = '';
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarClientes();
  }

  Future<void> _cargarClientes() async {
    try {
      final clientes = await _repository.listar();
      if (!mounted) return;

      setState(() {
        _clientes = clientes;
        _cargando = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = 'No se pudieron cargar los clientes: $e';
      });
    }
  }

  Future<void> _abrirFormulario({modelo.Cliente? cliente}) async {
    final resultado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NuevoClienteScreen(editar: cliente)),
    );

    if (resultado == true) {
      await _cargarClientes();
    }
  }

  String _telefono(String? telefono) {
    if (telefono == null || telefono.isEmpty) return 'Sin teléfono';
    return 'Tel. $telefono';
  }

  @override
  Widget build(BuildContext context) {
    final consulta = _q.trim().toLowerCase();

    final lista = _clientes.where((cliente) {
      final nombre = cliente.nombreCompleto.toLowerCase();
      final telefono = (cliente.clienteTelefono ?? '').toLowerCase();
      return nombre.contains(consulta) || telefono.contains(consulta);
    }).toList();

    return AppScaffold(
      subTabs: const ['Empleados', 'Clientes'],
      subIndex: 1,
      onSubTap: (i) {
        if (i == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const EmpleadosScreen()),
          );
        }
      },
      child: ScreenBody(
        children: [
          const AppHeader(
            title: 'Clientes',
            subtitle: 'Clientes de tu negocio',
          ),
          const SizedBox(height: 10),
          const Text(
            'Tus clientes, a la mano.',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Consulta los datos de tus clientes y su historial de compras.',
            style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          SearchBox(
            'Buscar por nombre o teléfono',
            onChanged: (v) => setState(() => _q = v),
          ),
          PrimaryButton(
            'Agregar cliente',
            icon: Icons.add,
            onPressed: () => _abrirFormulario(),
          ),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ClientesSaldoScreen()),
              );
            },
            child: const BannerNote('Ver clientes con saldo pendiente  →'),
          ),
          PillTabs(['Todos · ${lista.length}']),
          if (_cargando)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          if (!_cargando && _error == null)
            for (final cliente in lista)
              PersonTile(
                cliente.nombreCompleto,
                _telefono(cliente.clienteTelefono),
                onTap: () => _abrirFormulario(cliente: cliente),
              ),
          if (!_cargando && _error == null && lista.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Todavía no hay clientes registrados.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
