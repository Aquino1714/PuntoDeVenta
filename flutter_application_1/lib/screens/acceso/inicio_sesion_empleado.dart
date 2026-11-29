import 'package:material_ui/material_ui.dart';

import '../../colors/colors.dart';
import '../../database/auth_repository.dart';
import '../../database/business_repository.dart';
import '../../database/sesion_usuario.dart';
import '../../widgets/barra_navegacion.dart' show nombreNegocioActual;
import '../negocio/screen5.dart';

class Screen2 extends StatefulWidget {
  const Screen2({super.key});

  @override
  State<Screen2> createState() => _Screen2State();
}

class _Screen2State extends State<Screen2> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _iniciandoSesion = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _mostrarAviso(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _login() async {
    if (_iniciandoSesion) return;

    final correo = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (correo.isEmpty || password.isEmpty) {
      _mostrarAviso('Escribe tu correo y tu contraseña.');
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _iniciandoSesion = true);

    try {
      final usuario = await AuthRepository().iniciarSesion(
        correo: correo,
        password: password,
      );

      if (!mounted) return;

      if (usuario == null) {
        _mostrarAviso('Correo o contraseña incorrectos.');
        return;
      }

      final rol = usuario['rol_nombre']?.toString().trim().toLowerCase() ?? '';

      if (rol != 'empleado') {
        _mostrarAviso('Esta pantalla es únicamente para empleados.');
        return;
      }

      final usuarioId = (usuario['usuario_id'] as num).toInt();
      final negocioId = (usuario['negocio_id'] as num?)?.toInt();

      if (negocioId == null) {
        _mostrarAviso('Tu cuenta no tiene un negocio asignado.');
        return;
      }

      final negocio = await BusinessRepository().obtenerNegocioEmpleado(
        usuarioId: usuarioId,
        negocioId: negocioId,
        
      );
        debugPrint('=== NEGOCIO DEL EMPLEADO ===');
        debugPrint('USUARIO ID: $usuarioId');
        debugPrint('NEGOCIO ID: $negocioId');
        debugPrint('NEGOCIO: $negocio');

      if (!mounted) return;

      if (negocio == null) {
        _mostrarAviso(
          'Tu cuenta o negocio están inactivos, o no tienes acceso.',
        );
        return;
      }

      final nombreNegocio =
          negocio['negocio_nombre_comercial']?.toString() ?? '';

      if (nombreNegocio.isEmpty) {
        _mostrarAviso('No se pudo identificar tu negocio.');
        return;
      }

      final nombre = usuario['usuario_nombre']?.toString() ?? '';
      final apellido = usuario['usuario_apellido_paterno']?.toString() ?? '';
      final apellidoMaterno =
          usuario['usuario_apellido_materno']?.toString() ?? '';

      final nombreCompleto = [
        nombre,
        apellido,
        apellidoMaterno,
      ].where((dato) => dato.isNotEmpty).join(' ');

      SesionUsuario.iniciar(
        id: usuarioId,
        nombreUsuario: nombreCompleto,
        correoUsuario: correo,
        rolUsuario: rol,
        idNegocio: negocioId,
      );

      SesionUsuario.seleccionarNegocio(negocioId);
      nombreNegocioActual = nombreNegocio;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/inicio'),
          builder: (_) => Screen5(businessName: nombreNegocio),
        ),
      );
    } on CuentaInactivaException catch (e) {
  if (!mounted) return;
  _mostrarAviso(e.toString());
} catch (e, stackTrace) {
  debugPrint('ERROR LOGIN EMPLEADO: $e');
  debugPrint('$stackTrace');
  if (!mounted) return;
  _mostrarAviso('No se pudo iniciar sesión. Inténtalo nuevamente.');
}
    finally {
      if (mounted) {
        setState(() => _iniciandoSesion = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: SingleChildScrollView(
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
                      color: Colors.white,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.maybePop(context),
                        child: const SizedBox(
                          width: 50,
                          height: 50,
                          child: Icon(
                            Icons.keyboard_return,
                            color: AppColors.primary,
                            size: 30,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Column(
                      children: [
                        Text(
                          'MY BUSINESS',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Iniciar sesión con cuenta\nempleado',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              const Text(
                '¡Hola nuevo usuario!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Colors.white),
              ),
              const SizedBox(height: 40),
              const Text(
                'Inicia sesión con los datos que\nte asignaron en tu nuevo empleo',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Colors.white),
              ),
              const SizedBox(height: 40),
              const _FieldLabel('Correo electrónico'),
              const SizedBox(height: 8),
              _RoundedTextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 24),
              const _FieldLabel('Contraseña'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _RoundedTextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _login(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _EyeButton(
                    obscured: _obscurePassword,
                    onTap: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              Container(height: 3, color: Colors.white),
              const SizedBox(height: 28),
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
                  onPressed: _iniciandoSesion ? null : _login,
                  child: _iniciandoSesion
                      ? const CircularProgressIndicator()
                      : const Text(
                          'Iniciar sesión',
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
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }
}

class _EyeButton extends StatelessWidget {
  final bool obscured;
  final VoidCallback onTap;

  const _EyeButton({required this.obscured, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(
        side: BorderSide(color: Colors.white, width: 3),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 58,
          height: 58,
          child: Icon(
            obscured
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: Colors.white,
            size: 30,
          ),
        ),
      ),
    );
  }
}

class _RoundedTextField extends StatelessWidget {
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  const _RoundedTextField({
    required this.controller,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(33)),
      borderSide: BorderSide(color: Colors.white, width: 3),
    );

    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      cursorColor: Colors.white,
      style: const TextStyle(fontSize: 18, color: Colors.white),
      decoration: const InputDecoration(
        contentPadding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        enabledBorder: border,
        focusedBorder: border,
        border: border,
      ),
    );
  }
}
