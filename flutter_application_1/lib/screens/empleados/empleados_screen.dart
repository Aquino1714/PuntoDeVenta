import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../database/empleado_repository.dart';
import '../../database/sesion_usuario.dart';
import '../../widgets/widgets.dart';
import '../clientes/clientes_screen.dart';
import '../../formularios/nuevo_empleado_screen.dart';
import 'ficha_empleado_screen.dart';

class EmpleadosScreen extends StatefulWidget {
  const EmpleadosScreen({super.key});

  @override
  State<EmpleadosScreen> createState() => _EmpleadosScreenState();
}

class _EmpleadosScreenState extends State<EmpleadosScreen> {
  final EmpleadoRepository _repository = EmpleadoRepository();

  String _q = '';
  String _filtro = 'Todos';

  List<Empleado> _empleados = [];
  double _nominaMensual = 0;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    if (SesionUsuario.esAdministrador) {
      _cargarDatos();
    }
  }

  Future<void> _cargarDatos() async {
    if (!SesionUsuario.esAdministrador) return;

    if (mounted) {
      setState(() {
        _cargando = true;
        _error = null;
      });
    }

    try {
      final empleados = await _repository.obtenerEmpleados(
        incluirInactivos: true,
      );
      final nomina = await _repository.obtenerNominaMensual();

      if (!mounted) return;

      setState(() {
        _empleados = empleados;
        _nominaMensual = nomina;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  int get _totalActivos =>
      _empleados.where((empleado) => empleado.activo).length;

  int get _totalInactivos =>
      _empleados.where((empleado) => !empleado.activo).length;

  List<Empleado> get _empleadosFiltrados {
    final busqueda = _q.trim().toLowerCase();

    return _empleados.where((empleado) {
      final coincideFiltro = switch (_filtro) {
        'Activos' => empleado.activo,
        'Inactivos' => !empleado.activo,
        _ => true,
      };

      final coincideBusqueda =
          busqueda.isEmpty ||
          empleado.nombre.toLowerCase().contains(busqueda) ||
          empleado.telefono.toLowerCase().contains(busqueda) ||
          empleado.correo.toLowerCase().contains(busqueda);

      return coincideFiltro && coincideBusqueda;
    }).toList();
  }

  Future<void> _abrirFormulario() async {
    if (!SesionUsuario.esAdministrador) return;

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NuevoEmpleadoScreen()),
    );

    if (!mounted) return;
    await _cargarDatos();
  }

  Future<void> _abrirFicha(Empleado empleado) async {
    if (!SesionUsuario.esAdministrador) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FichaEmpleadoScreen(empleado: empleado),
      ),
    );

    if (!mounted) return;
    await _cargarDatos();
  }

  @override
  Widget build(BuildContext context) {
    // La gestión de empleados es exclusiva del administrador.
    if (!SesionUsuario.esAdministrador) {
      return AppScaffold(
        child: ScreenBody(
          children: [
            const AppHeader(title: 'Empleados'),
            const SizedBox(height: 40),
            const Icon(Icons.lock_outline, size: 58, color: Colors.red),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'Acceso restringido',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text(
                'Tu cuenta de empleado no tiene permiso para administrar empleados.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ],
        ),
      );
    }

    final lista = _empleadosFiltrados;

    return AppScaffold(
      subTabs: const ['Empleados', 'Clientes'],
      subIndex: 0,
      onSubTap: (i) {
        if (i == 1) {
          goReplace(context, const ClientesScreen());
        }
      },
      child: ScreenBody(
        children: [
          const AppHeader(title: 'Comercial Centro'),
          const SizedBox(height: 6),

          DarkCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _Stat('Empleados activos', '$_totalActivos'),
                _Stat('Nómina mensual', money(_nominaMensual)),
              ],
            ),
          ),

          SearchBox(
            'Buscar por nombre, teléfono o correo',
            onChanged: (v) => setState(() => _q = v),
          ),

          PrimaryButton(
            'Agregar empleado',
            icon: Icons.add,
            onPressed: _abrirFormulario,
          ),

          const SizedBox(height: 8),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FiltroEmpleado(
                texto: 'Todos',
                cantidad: _empleados.length,
                seleccionado: _filtro == 'Todos',
                onTap: () => setState(() => _filtro = 'Todos'),
              ),
              _FiltroEmpleado(
                texto: 'Activos',
                cantidad: _totalActivos,
                seleccionado: _filtro == 'Activos',
                onTap: () => setState(() => _filtro = 'Activos'),
              ),
              _FiltroEmpleado(
                texto: 'Inactivos',
                cantidad: _totalInactivos,
                seleccionado: _filtro == 'Inactivos',
                onTap: () => setState(() => _filtro = 'Inactivos'),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (_cargando)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text(
                    'No se pudieron cargar los empleados.',
                    style: TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    'Reintentar',
                    icon: Icons.refresh,
                    onPressed: _cargarDatos,
                  ),
                ],
              ),
            )
          else ...[
            for (final empleado in lista)
              PersonTile(
                empleado.nombre,
                empleado.subtitulo,
                trailing: empleado.activo ? 'Activo' : 'Inactivo',
                chip: true,
                onTap: () => _abrirFicha(empleado),
              ),

            if (lista.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'Sin resultados',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _FiltroEmpleado extends StatelessWidget {
  final String texto;
  final int cantidad;
  final bool seleccionado;
  final VoidCallback onTap;

  const _FiltroEmpleado({
    required this.texto,
    required this.cantidad,
    required this.seleccionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text('$texto · $cantidad'),
      selected: seleccionado,
      onSelected: (_) => onTap(),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;

  const _Stat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
