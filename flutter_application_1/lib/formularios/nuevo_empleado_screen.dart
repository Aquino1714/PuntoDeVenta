
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/data.dart';
import '../database/empleado_repository.dart';
import '../utils/validators.dart';
import '../widgets/widgets.dart';
import '../colors/colors.dart';
class NuevoEmpleadoScreen extends StatefulWidget {
  final Empleado? editar;

  const NuevoEmpleadoScreen({super.key, this.editar});

  @override
  State<NuevoEmpleadoScreen> createState() => _NuevoEmpleadoScreenState();
}

class _NuevoEmpleadoScreenState extends State<NuevoEmpleadoScreen> {
  final _form = GlobalKey<FormState>();
  final _repository = EmpleadoRepository();

  static const _periodos = ['Semanal', 'Quincenal', 'Mensual'];

  static const _cargos = [
    'Cajero',
    'Vendedor',
    'Encargado',
    'Gerente',
    'Supervisor',
    'Almacenista',
    'Auxiliar',
  ];

  static const _turnos = [
    'Matutino',
    'Vespertino',
    'Nocturno',
    'Mixto',
  ];

  static const double _salarioMaximo = 100000;

  late final Empleado? _emp = widget.editar;

  late final _nombre = TextEditingController(text: _emp?.nombre ?? '');
  late final _telefono = TextEditingController(text: _emp?.telefono ?? '');
  late final _correo = TextEditingController(text: _emp?.correo ?? '');
  late final _direccion = TextEditingController(text: _emp?.direccion ?? '');
  late final _cargo = TextEditingController(text: _emp?.cargo ?? '');
  late final _turno = TextEditingController(text: _emp?.turno ?? '');
  late final _salario = TextEditingController(
    text: _emp == null ? '' : _emp.salario.toStringAsFixed(2),
  );
  late final _emergencia = TextEditingController(
    text: _emp?.emergencia ?? '',
  );

  final _password = TextEditingController();
  final _confirmarPassword = TextEditingController();

  late int _per = _emp == null
      ? 1
      : (!_periodos.contains(_emp.periodicidad)
            ? 1
            : _periodos.indexOf(_emp.periodicidad));

  late String? _cargoSeleccionado = _cargos.contains(_emp?.cargo)
      ? _emp?.cargo
      : null;

  late String? _turnoSeleccionado = _turnos.contains(_emp?.turno)
      ? _emp?.turno
      : null;

  late bool _atender = _emp?.atender ?? true;
  late bool _autorizar = _emp?.autorizar ?? true;
  late bool _reportes = _emp?.reportes ?? false;

  bool _guardando = false;

  static final List<TextInputFormatter> _salarioFormatters = [
    TextInputFormatter.withFunction((oldValue, newValue) {
      final valido = RegExp(r'^\d{0,6}(\.\d{0,2})?$');
      return valido.hasMatch(newValue.text) ? newValue : oldValue;
    }),
  ];

  @override
  void dispose() {
    for (final c in [
      _nombre,
      _telefono,
      _correo,
      _direccion,
      _cargo,
      _turno,
      _salario,
      _emergencia,
      _password,
      _confirmarPassword,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validarPassword(String? valor) {
    if (valor == null || valor.isEmpty) {
      return 'La contraseña es obligatoria';
    }

    if (valor.length < 8) {
      return 'Debe tener al menos 8 caracteres';
    }

    if (!RegExp(r'[A-Z]').hasMatch(valor)) {
      return 'Incluye al menos una letra mayúscula';
    }

    if (!RegExp(r'[a-z]').hasMatch(valor)) {
      return 'Incluye al menos una letra minúscula';
    }

    if (!RegExp(r'[0-9]').hasMatch(valor)) {
      return 'Incluye al menos un número';
    }

    return null;
  }

  String? _validarConfirmacion(String? valor) {
    if (valor == null || valor.isEmpty) {
      return 'Confirma la contraseña';
    }

    if (valor != _password.text) {
      return 'Las contraseñas no coinciden';
    }

    return null;
  }

  String? _validarDireccion(String? valor) {
    if (valor == null || valor.trim().isEmpty) {
      return 'Ingresa la dirección del empleado';
    }

    final texto = valor.trim();

    if (texto.length < 8) {
      return 'Escribe una dirección más completa';
    }

    if (texto.length > 150) {
      return 'Máximo 150 caracteres';
    }

    final tieneLetras =
        RegExp(r'[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]').hasMatch(texto);
    final tieneNumero = RegExp(r'\d').hasMatch(texto);
    final palabras = texto.split(RegExp(r'\s+'));

    if (!tieneLetras || !tieneNumero || palabras.length < 3) {
      return 'Indica calle, número exterior y localidad';
    }

    if (!RegExp(
      r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9\s.,#\-]+$",
    ).hasMatch(texto)) {
      return 'La dirección contiene caracteres no válidos';
    }

    return null;
  }

  String? _validarCargo(String? valor) {
    if (valor == null || !_cargos.contains(valor)) {
      return 'Selecciona un cargo válido';
    }
    return null;
  }

  String? _validarTurno(String? valor) {
    if (valor == null || !_turnos.contains(valor)) {
      return 'Selecciona un turno válido';
    }
    return null;
  }

  String? _validarSalario(String? valor) {
    return V.monto(valor, max: _salarioMaximo);
  }

  String? _validarEmergencia(String? valor) {
    if (valor == null || valor.trim().isEmpty) {
      return null;
    }

    final texto = valor.trim();

    if (texto.length > 100) {
      return 'Máximo 100 caracteres';
    }

    final coincidencia = RegExp(
      r'^(.+?)\s*[-–]\s*(\d{10})$',
    ).firstMatch(texto);

    if (coincidencia == null) {
      return 'Usa el formato: Nombre Apellido - 5512345678';
    }

    final nombreContacto = coincidencia.group(1)!.trim();
    final telefonoContacto = coincidencia.group(2)!;

    final errorNombre = V.nombre(nombreContacto);
    if (errorNombre != null) {
      return 'Escribe un nombre válido para el contacto';
    }

    final errorTelefono = V.telefono(telefonoContacto);
    if (errorTelefono != null) {
      return 'El teléfono de emergencia debe tener 10 dígitos';
    }

    return null;
  }

  Future<void> _guardar() async {
    if (_guardando) return;

    if (!_form.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Revisa los campos marcados en rojo'),
        ),
      );
      return;
    }

    setState(() => _guardando = true);

    try {
      final salario = double.parse(_salario.text.trim());

      if (_emp == null) {
        await _repository.registrarEmpleado(
          nombre: _nombre.text.trim(),
          telefono: _telefono.text.trim(),
          correo: _correo.text.trim(),
          password: _password.text,
          direccion: _direccion.text.trim(),
          puesto: _cargoSeleccionado!,
          turno: _turnoSeleccionado!,
          sueldoBase: salario,
          periodicidadPago: _periodos[_per].toLowerCase(),
          contactoEmergencia: _emergencia.text.trim(),
          atender: _atender,
          autorizarCreditos: _autorizar,
          consultarReportes: _reportes,
        );
      } else {
        await _repository.actualizarEmpleado(
          empleadoId: _emp.id,
          nombre: _nombre.text.trim(),
          telefono: _telefono.text.trim(),
          correo: _correo.text.trim(),
          direccion: _direccion.text.trim(),
          puesto: _cargoSeleccionado!,
          turno: _turnoSeleccionado!,
          sueldoBase: salario,
          periodicidadPago: _periodos[_per].toLowerCase(),
          contactoEmergencia: _emergencia.text.trim(),
          atender: _atender,
          autorizarCreditos: _autorizar,
          consultarReportes: _reportes,
        );
      }

      if (!mounted) return;

      saveAndBack(
        context,
        _emp == null
            ? 'Empleado registrado correctamente'
            : 'Empleado actualizado correctamente',
      );
    } catch (e) {
      if (!mounted) return;

      final mensaje = e.toString().replaceFirst('Exception: ', '');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje)),
      );
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  Widget _selector({
    required String etiqueta,
    required String? valor,
    required List<String> opciones,
    required String? Function(String?) validador,
    required ValueChanged<String?> alCambiar,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            initialValue: valor,
            isExpanded: true,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: validador,
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 12,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.6,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: const BorderSide(color: Colors.red),
              ),
            ),
            hint: const Text('Seleccionar'),
            items: opciones.map((opcion) {
              return DropdownMenuItem<String>(
                value: opcion,
                child: Text(opcion),
              );
            }).toList(),
            onChanged: alCambiar,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AppScaffold(
    child: ScreenBody(
      children: [
        AppHeader(
          title: _emp == null ? 'Nuevo empleado' : 'Editar empleado',
          subtitle: 'Datos personales y laborales',
          back: true,
        ),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Datos personales'),
              LabeledField(
                'Nombre completo *',
                'Mariana Torres Ruiz',
                controller: _nombre,
                validator: V.nombre,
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

              if (_emp == null) ...[
                const SectionTitle('Cuenta de acceso'),
                LabeledField(
                  'Contraseña *',
                  'Mínimo 8 caracteres',
                  controller: _password,
                  validator: _validarPassword,
                  obscureText: true,
                ),
                LabeledField(
                  'Confirmar contraseña *',
                  'Repite la contraseña',
                  controller: _confirmarPassword,
                  validator: _validarConfirmacion,
                  obscureText: true,
                ),
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'La contraseña será utilizada por el empleado para iniciar sesión.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],

              LabeledField(
                'Dirección *',
                'Calle, número exterior y localidad',
                controller: _direccion,
                validator: _validarDireccion,
              ),

              const SectionTitle('Datos laborales'),
              FieldRow(
                _selector(
                  etiqueta: 'Cargo *',
                  valor: _cargoSeleccionado,
                  opciones: _cargos,
                  validador: _validarCargo,
                  alCambiar: (valor) {
                    setState(() {
                      _cargoSeleccionado = valor;
                      _cargo.text = valor ?? '';
                    });
                  },
                ),
                _selector(
                  etiqueta: 'Turno *',
                  valor: _turnoSeleccionado,
                  opciones: _turnos,
                  validador: _validarTurno,
                  alCambiar: (valor) {
                    setState(() {
                      _turnoSeleccionado = valor;
                      _turno.text = valor ?? '';
                    });
                  },
                ),
              ),
              LabeledField(
                'Salario mensual *',
                'Máximo \$100,000.00',
                controller: _salario,
                validator: _validarSalario,
                prefixText: '\$ ',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: _salarioFormatters,
              ),
              Segmented(
                'Periodicidad',
                _periodos,
                selected: _per,
                onChanged: (i) => setState(() => _per = i),
              ),
              LabeledField(
                'Contacto de emergencia',
                'Nombre Apellido - 5512345678',
                controller: _emergencia,
                validator: _validarEmergencia,
              ),

              const SectionTitle('Permisos'),
              SwitchRow(
                'Atender clientes',
                _atender,
                onChanged: (v) => setState(() => _atender = v),
              ),
              SwitchRow(
                'Autorizar créditos',
                _autorizar,
                onChanged: (v) => setState(() => _autorizar = v),
              ),
              SwitchRow(
                'Ver reportes',
                _reportes,
                onChanged: (v) => setState(() => _reportes = v),
              ),

              const SizedBox(height: 14),
              PrimaryButton(
                _guardando
                    ? 'Guardando...'
                    : (_emp == null ? 'Guardar empleado' : 'Guardar cambios'),
                onPressed: _guardando ? () {} : _guardar,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
