import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../database/empleado_repository.dart';
import '../../widgets/widgets.dart';
import '../../formularios/registrar_nomina_screen.dart';
import '../../formularios/nuevo_empleado_screen.dart';

class FichaEmpleadoScreen extends StatefulWidget {
  final Empleado empleado;

  const FichaEmpleadoScreen({super.key, required this.empleado});

  @override
  State<FichaEmpleadoScreen> createState() => _FichaEmpleadoScreenState();
}

class _FichaEmpleadoScreenState extends State<FichaEmpleadoScreen> {
  final EmpleadoRepository _repository = EmpleadoRepository();

  bool _cambiandoEstado = false;

  Future<void> _cambiarEstado() async {
    final nuevoEstado = !widget.empleado.activo;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(nuevoEstado ? 'Reactivar empleado' : 'Dar de baja'),
        content: Text(
          nuevoEstado
              ? '¿Deseas reactivar a ${widget.empleado.nombre}? '
                    'Podrá volver a iniciar sesión.'
              : '¿Deseas dar de baja a ${widget.empleado.nombre}? '
                    'Ya no podrá iniciar sesión, pero se conservarán sus datos '
                    'e historial de pagos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(nuevoEstado ? 'Reactivar' : 'Dar de baja'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() => _cambiandoEstado = true);

    try {
      await _repository.cambiarEstadoEmpleado(
        empleadoId: widget.empleado.id,
        activo: nuevoEstado,
      );

      if (!mounted) return;

      setState(() {
        widget.empleado.activo = nuevoEstado;
        _cambiandoEstado = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nuevoEstado
                ? 'Empleado reactivado correctamente.'
                : 'Empleado dado de baja correctamente.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _cambiandoEstado = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo cambiar el estado: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.empleado;

    return AppScaffold(
      child: ScreenBody(
        children: [
          const AppHeader(title: 'Ficha de empleado', back: true),

          ProfileHeader(
            e.nombre,
            '${e.cargo} · ${e.activo ? 'Activo' : 'Inactivo'}',
          ),

          const SectionTitle('Información general'),

          InfoBox(
            children: [
              InfoRow('Teléfono', phoneFmt(e.telefono)),
              InfoRow('Correo', e.correo),
              InfoRow('Dirección', e.direccion.isEmpty ? '—' : e.direccion),
              InfoRow('Turno', e.turno),
              InfoRow('Periodicidad', e.periodicidad),
            ],
          ),

          DarkAmount(
            label: 'Salario mensual · ${DateTime.now().year}',
            amount: money(e.salario),
          ),

          const SectionTitle('Periodos de cobro'),

          InfoBox(
            children: e.periodos.isEmpty
                ? [
                    const Padding(
                      padding: EdgeInsets.all(6),
                      child: Text(
                        'Aún no hay pagos registrados',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ]
                : [for (final p in e.periodos) InfoRow(p.titulo, p.estado)],
          ),

          const SizedBox(height: 10),

          if (e.activo) ...[
            PrimaryButton(
              'Registrar nómina',
              onPressed: () => go(context, RegistrarNominaScreen(empleado: e)),
            ),
            const SizedBox(height: 8),
          ],

          OutlinedButton(
            onPressed: () => go(context, NuevoEmpleadoScreen(editar: e)),
            child: const Text('Editar empleado'),
          ),

          const SizedBox(height: 8),

          OutlinedButton(
            onPressed: _cambiandoEstado ? null : _cambiarEstado,
            child: _cambiandoEstado
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(e.activo ? 'Dar de baja' : 'Reactivar empleado'),
          ),
        ],
      ),
    );
  }
}
