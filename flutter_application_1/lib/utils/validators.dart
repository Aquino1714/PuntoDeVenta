import 'package:flutter/services.dart';

import '../data/data.dart';

class V {
  static final phoneFormatters = <TextInputFormatter>[
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(10),
  ];

  static final amountFormatters = <TextInputFormatter>[
    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
  ];

  static final noSpaces = <TextInputFormatter>[
    FilteringTextInputFormatter.deny(RegExp(r'\s')),
  ];

  // ------------------------------------------------------------
  // CAMPO OBLIGATORIO
  // ------------------------------------------------------------

  static String? requerido(String? v, [String msg = 'Campo obligatorio']) =>
      (v == null || v.trim().isEmpty) ? msg : null;

  // ------------------------------------------------------------
  // NOMBRE
  // ------------------------------------------------------------

  static String? nombre(String? v) {
    final r = requerido(v, 'Escribe el nombre');
    if (r != null) return r;

    final texto = v!.trim();

    if (!RegExp(r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ\s.'-]+$").hasMatch(texto)) {
      return 'Solo se permiten letras';
    }

    final letras = texto.replaceAll(RegExp(r"[^A-Za-zÁÉÍÓÚÜÑáéíóúüñ]"), '');

    if (letras.length < 2) {
      return 'Escribe al menos 2 letras';
    }

    if (texto.length > 40) {
      return 'Máximo 40 caracteres';
    }

    return null;
  }

  // ------------------------------------------------------------
  // TELÉFONO
  // ------------------------------------------------------------

  static String? telefono(String? v) {
    if (v == null || v.trim().isEmpty) {
      return 'Ingresa el teléfono';
    }

    final texto = v.trim();

    if (!RegExp(r'^\d+$').hasMatch(texto)) {
      return 'Solo se permiten números';
    }

    if (texto.length != 10) {
      return 'Debe tener 10 dígitos (${texto.length}/10)';
    }

    return null;
  }

  // ------------------------------------------------------------
  // CORREO ELECTRÓNICO
  // ------------------------------------------------------------

  static String? correo(String? v) {
    if (v == null || v.trim().isEmpty) {
      return 'Ingresa el correo electrónico';
    }

    final email = v.trim();

    if (email.length > 100) {
      return 'El correo no puede superar 100 caracteres';
    }

    if (email.contains(' ') || email.contains('..')) {
      return 'Correo electrónico no válido';
    }

    final partes = email.split('@');

    if (partes.length != 2) {
      return 'Correo no válido (ej. nombre@correo.com)';
    }

    final local = partes[0];
    final dominio = partes[1];

    if (local.isEmpty ||
        local.length > 64 ||
        local.startsWith('.') ||
        local.endsWith('.')) {
      return 'Correo electrónico no válido';
    }

    if (dominio.isEmpty || dominio.length > 253) {
      return 'Correo electrónico no válido';
    }

    final formatoValido = RegExp(
      r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@"
      r"[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?"
      r"(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$",
    );

    if (!formatoValido.hasMatch(email)) {
      return 'Correo no válido (ej. nombre@correo.com)';
    }

    final extension = dominio.split('.').last;

    if (extension.length < 2) {
      return 'La extensión del correo no es válida';
    }

    return null;
  }

  // ------------------------------------------------------------
  // CONTRASEÑA
  // ------------------------------------------------------------

  static String? password(String? v) {
    if (v == null || v.isEmpty) {
      return 'Ingresa una contraseña';
    }

    if (v.length < 8) {
      return 'Debe tener al menos 8 caracteres';
    }

    if (!RegExp(r'[A-Z]').hasMatch(v)) {
      return 'Agrega al menos una mayúscula';
    }

    if (!RegExp(r'[a-z]').hasMatch(v)) {
      return 'Agrega al menos una minúscula';
    }

    if (!RegExp(r'[0-9]').hasMatch(v)) {
      return 'Agrega al menos un número';
    }

    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(v)) {
      return 'Agrega al menos un carácter especial';
    }

    if (v.length > 128) {
      return 'Máximo 128 caracteres';
    }

    return null;
  }

  static String? confirmarPassword(
    String? confirmacion,
    String passwordOriginal,
  ) {
    if (confirmacion == null || confirmacion.isEmpty) {
      return 'Confirma la contraseña';
    }

    if (confirmacion != passwordOriginal) {
      return 'Las contraseñas no coinciden';
    }

    return null;
  }

  // ------------------------------------------------------------
  // TEXTO OBLIGATORIO Y OPCIONAL
  // ------------------------------------------------------------

  static String? textoObligatorio(String? v, String campo, {int max = 40}) {
    final r = requerido(v, 'Indica $campo');
    if (r != null) return r;

    final texto = v!.trim();

    if (texto.length < 2) {
      return '$campo debe tener al menos 2 caracteres';
    }

    if (texto.length > max) {
      return '$campo no puede superar $max caracteres';
    }

    return null;
  }

  static String? textoOpcional(String? v, {int max = 150}) {
    if (v == null || v.trim().isEmpty) return null;

    if (v.trim().length > max) {
      return 'Máximo $max caracteres';
    }

    return null;
  }

 
  // MONTO
 
  static String? monto(String? v, {double? max}) {
    if (v == null || v.trim().isEmpty) {
      return 'Ingresa un monto';
    }

    final texto = v.trim();
    final n = double.tryParse(texto);

    if (n == null || !n.isFinite) {
      return 'Monto no válido';
    }

    if (n <= 0) {
      return 'El monto debe ser mayor a 0';
    }

    if (texto.contains('.') && texto.split('.').last.length > 2) {
      return 'Solo se permiten 2 decimales';
    }

    if (max != null && n > max) {
      return 'No puede ser mayor a ${money(max)}';
    }

    return null;
  }

  // ------------------------------------------------------------
  // CONTACTO DE EMERGENCIA
  // ------------------------------------------------------------

  static String? emergencia(String? v) {
    if (v == null || v.trim().isEmpty) return null;

    if (v.trim().length < 3) {
      return 'Escribe un contacto válido';
    }

    if (v.trim().length > 100) {
      return 'Máximo 100 caracteres';
    }

    return null;
  }
}
