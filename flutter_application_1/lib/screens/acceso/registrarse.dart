import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../colors/colors.dart';
import '../../utils/validators.dart';
import '../finanzas/finanzas_cuenta.dart' show estado;
import 'lista_negocios.dart';
import '../../database/auth_repository.dart';
import '../../database/sesion_usuario.dart';

/// Pantalla para crear la cuenta de administrador.
class Screen3 extends StatefulWidget {
  const Screen3({super.key});

  @override
  State<Screen3> createState() => _Screen3State();
}

class _Screen3State extends State<Screen3> {
  bool _guardando = false;

  final _formKey = GlobalKey<FormState>();
  final _confirmKey = GlobalKey<FormFieldState<String>>();

  final _nameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _motherLastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _nameController.dispose();
    _lastNameController.dispose();
    _motherLastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  // Validaciones

  static final _soloLetrasFormatter = FilteringTextInputFormatter.allow(
    RegExp(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ\s.'-]"),
  );

  String? _validarNombre(
    String? v, {
    required String campo,
    bool obligatorio = true,
  }) {
    final texto = (v ?? '').trim();

    if (texto.isEmpty) {
      return obligatorio ? 'Escribe $campo' : null;
    }

    final letras = texto.replaceAll(RegExp(r'[^A-Za-zÁÉÍÓÚÜÑáéíóúüñ]'), '');

    if (letras.length < 2) {
      return 'Escribe al menos 2 letras';
    }

    return null;
  }

  String? _validarPassword(String? v) {
    final p = v ?? '';

    if (p.isEmpty) return 'Crea una contraseña';

    if (p.length < 10) {
      return 'Mínimo 10 caracteres (${p.length}/10)';
    }

    if (p.length > 64) return 'Máximo 64 caracteres';

    if (RegExp(r'\s').hasMatch(p)) {
      return 'No se permiten espacios';
    }

    if (!RegExp(r'[A-ZÁÉÍÓÚÜÑ]').hasMatch(p)) {
      return 'Incluye al menos una mayúscula';
    }

    if (!RegExp(r'[a-záéíóúüñ]').hasMatch(p)) {
      return 'Incluye al menos una minúscula';
    }

    if (!RegExp(r'[0-9]').hasMatch(p)) {
      return 'Incluye al menos un número';
    }

    if (!RegExp(r'[^A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9\s]').hasMatch(p)) {
      return 'Incluye al menos un carácter especial';
    }

    final minuscula = p.toLowerCase();

    const prohibidas = [
      'password',
      'password123',
      'admin123',
      'qwerty',
      'qwerty123',
      '123456',
      '12345678',
      '123456789',
      'abcdef',
      'abc123',
      'iloveyou',
      'welcome',
    ];

    if (prohibidas.contains(minuscula)) {
      return 'Esta contraseña es demasiado común';
    }

    if (RegExp(r'(.)\1{3,}').hasMatch(minuscula)) {
      return 'Evita repetir el mismo carácter 4 veces';
    }

    const secuencias = [
      '0123456789',
      '9876543210',
      'abcdefghijklmnopqrstuvwxyz',
      'zyxwvutsrqponmlkjihgfedcba',
      'qwertyuiop',
      'poiuytrewq',
      'asdfghjkl',
      'lkjhgfdsa',
      'zxcvbnm',
      'mnbvcxz',
    ];

    for (final secuencia in secuencias) {
      for (int i = 0; i <= secuencia.length - 4; i++) {
        final fragmento = secuencia.substring(i, i + 4);

        if (minuscula.contains(fragmento)) {
          return 'Evita utilizar secuencias fáciles de adivinar';
        }
      }
    }

    final correo = _emailController.text.trim().toLowerCase();
    final nombre = _nameController.text.trim().toLowerCase();
    final usuarioCorreo = correo.split('@').first;

    if (nombre.length >= 3 && minuscula.contains(nombre)) {
      return 'No utilices tu nombre en la contraseña';
    }

    if (usuarioCorreo.length >= 4 && minuscula.contains(usuarioCorreo)) {
      return 'No utilices tu correo en la contraseña';
    }

    return null;
  }

  String? _validarConfirmacion(String? valor) {
    if (valor == null || valor.isEmpty) {
      return 'Confirma tu contraseña';
    }

    if (valor != _passwordController.text) {
      return 'Las contraseñas no coinciden';
    }

    return null;
  }

  // Crear cuenta

  Future<void> _createAccount() async {
    if (_guardando) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Revisa los campos marcados en rojo')),
        );
      return;
    }

    setState(() {
      _guardando = true;
    });

    final name = _nameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final motherLastName = _motherLastNameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    try {
      // Registrar administrador en SQLite con contraseña protegida.
      final usuarioId = await AuthRepository().registrarAdministrador(
        nombre: name,
        apellidoPaterno: lastName,
        apellidoMaterno: motherLastName,
        correo: email,
        password: password,
      );

      if (!mounted) return;

      final nombreCompleto = [
        name,
        lastName,
        motherLastName,
      ].where((e) => e.isNotEmpty).join(' ');

      // Iniciar sesión automáticamente.
      SesionUsuario.iniciar(
        id: usuarioId,
        nombreUsuario: nombreCompleto,
        correoUsuario: email,
        rolUsuario: 'administrador',
      );

      // Actualizar el perfil de la aplicación.
      estado.guardarPerfil(
        nombreCompleto,
        email,
        estado.telefono,
        'administrador',
      );

      // Abrir la lista de negocios del administrador.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Screen4(usuarioId: usuarioId)),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cuenta creada correctamente')),
      );
    } catch (e) {
      final error = e.toString();

      final mensaje =
          error.contains('UNIQUE') || error.contains('ya está registrado')
          ? 'Este correo electrónico ya está registrado'
          : 'No se pudo crear la cuenta. Inténtalo nuevamente.';

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensaje)));
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  // ---------------------------------------------------------------------
  // Interfaz
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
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
                        color: AppColors.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Navigator.maybePop(context),
                          child: const SizedBox(
                            width: 50,
                            height: 50,
                            child: Icon(
                              Icons.keyboard_return,
                              color: Colors.white,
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
                              color: AppColors.primary,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Crear cuenta',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 40),

                const Text(
                  '¡Bienvenido administrador!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: AppColors.muted),
                ),

                const SizedBox(height: 40),

                const _FieldLabel('Nombre'),
                const SizedBox(height: 8),
                _RoundedTextField(
                  controller: _nameController,
                  keyboardType: TextInputType.name,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  inputFormatters: [
                    _soloLetrasFormatter,
                    LengthLimitingTextInputFormatter(40),
                  ],
                  validator: (v) => _validarNombre(v, campo: 'tu nombre'),
                ),

                const SizedBox(height: 16),

                const _FieldLabel('Apellido Paterno'),
                const SizedBox(height: 8),
                _RoundedTextField(
                  controller: _lastNameController,
                  keyboardType: TextInputType.name,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  inputFormatters: [
                    _soloLetrasFormatter,
                    LengthLimitingTextInputFormatter(40),
                  ],
                  validator: (v) =>
                      _validarNombre(v, campo: 'tu apellido paterno'),
                ),

                const SizedBox(height: 16),

                const _FieldLabel('Apellido Materno'),
                const SizedBox(height: 8),
                _RoundedTextField(
                  controller: _motherLastNameController,
                  keyboardType: TextInputType.name,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  inputFormatters: [
                    _soloLetrasFormatter,
                    LengthLimitingTextInputFormatter(40),
                  ],
                  validator: (v) => _validarNombre(
                    v,
                    campo: 'tu apellido materno',
                    obligatorio: false,
                  ),
                ),

                const SizedBox(height: 16),

                const _FieldLabel('Correo electrónico'),
                const SizedBox(height: 8),
                _RoundedTextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    ...V.noSpaces,
                    LengthLimitingTextInputFormatter(100),
                  ],
                  validator: V.correo,
                ),

                const SizedBox(height: 16),

                const _FieldLabel('Crear contraseña'),
                const SizedBox(height: 8),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _RoundedTextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,

                        helperText: 'Mínimo 10 caracteres: mayúscula, minúscula, número y símbolo',
                        inputFormatters: [
                          ...V.noSpaces,
                          LengthLimitingTextInputFormatter(64),
                        ],
                        validator: _validarPassword,
                        onChanged: (_) {
                          if (_confirmController.text.isNotEmpty) {
                            _confirmKey.currentState?.validate();
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    _EyeButton(
                      obscured: _obscurePassword,
                      onTap: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                const _FieldLabel('Confirmar contraseña'),
                const SizedBox(height: 8),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _RoundedTextField(
                        fieldKey: _confirmKey,
                        controller: _confirmController,
                        obscureText: _obscureConfirm,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          ...V.noSpaces,
                          LengthLimitingTextInputFormatter(64),
                        ],
                        validator: _validarConfirmacion,
                        onSubmitted: (_) => _createAccount(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _EyeButton(
                      obscured: _obscureConfirm,
                      onTap: () {
                        setState(() {
                          _obscureConfirm = !_obscureConfirm;
                        });
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                Container(height: 3, color: AppColors.primary),

                const SizedBox(height: 24),

                SizedBox(
                  height: 66,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.primary.withValues(
                        alpha: 0.6,
                      ),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(33),
                      ),
                    ),
                    onPressed: _guardando ? null : _createAccount,
                    child: _guardando
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Crear cuenta',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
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
    );
  }
}

/// Etiqueta de cada campo.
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
        color: AppColors.primary,
      ),
    );
  }
}

/// Botón para mostrar u ocultar contraseñas.
class _EyeButton extends StatelessWidget {
  final bool obscured;
  final VoidCallback onTap;

  const _EyeButton({required this.obscured, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.primary, width: 3),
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
            color: AppColors.primary,
            size: 30,
          ),
        ),
      ),
    );
  }
}

/// Campo de texto personalizado.
class _RoundedTextField extends StatelessWidget {
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final List<TextInputFormatter>? inputFormatters;
  final String? helperText;
  final GlobalKey<FormFieldState<String>>? fieldKey;

  const _RoundedTextField({
    required this.controller,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
    this.onChanged,
    this.validator,
    this.inputFormatters,
    this.helperText,
    this.fieldKey,
  });

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(33)),
      borderSide: BorderSide(color: AppColors.primary, width: 3),
    );

    final errorColor = Colors.red.shade700;

    final errorBorder = OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(33)),
      borderSide: BorderSide(color: errorColor, width: 3),
    );

    return TextFormField(
      key: fieldKey,
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      inputFormatters: inputFormatters,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      style: const TextStyle(fontSize: 18),
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 18,
        ),
        enabledBorder: border,
        focusedBorder: border,
        border: border,
        errorBorder: errorBorder,
        focusedErrorBorder: errorBorder,
        errorStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: errorColor,
        ),
        errorMaxLines: 2,
        helperText: helperText,
        helperMaxLines: 2,
        helperStyle: const TextStyle(fontSize: 13, color: AppColors.muted),
      ),
    );
  }
}
