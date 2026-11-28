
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

  static String? requerido(
    String? v, [
    String msg = 'Campo obligatorio',
  ]) =>
      (v == null || v.trim().isEmpty) ? msg : null;

  static String? nombre(String? v) {
    final r = requerido(v, 'Escribe el nombre');
    if (r != null) return r;

    final texto = v!.trim();

    if (!RegExp(
      r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ\s.'-]+$",
    ).hasMatch(texto)) {
      return 'Solo se permiten letras';
    }

    final letras = texto.replaceAll(
      RegExp(r"[^A-Za-zÁÉÍÓÚÜÑáéíóúüñ]"),
      '',
    );

    if (letras.length < 2) {
      return 'Escribe al menos 2 letras';
    }

    if (texto.length > 40) {
      return 'Máximo 40 caracteres';
    }

    return null;
  }

  static String? telefono(String? v) {
    if (v == null || v.isEmpty) {
      return 'Ingresa el teléfono';
    }

    if (!RegExp(r'^\d+$').hasMatch(v)) {
      return 'Solo se permiten números';
    }

    if (v.length != 10) {
      return 'Debe tener 10 dígitos (${v.length}/10)';
    }

    return null;
  }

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

    if (local.isEmpty || local.length > 64 ||
        local.startsWith('.') || local.endsWith('.')) {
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

  static String? monto(String? v, {double? max}) {
    if (v == null || v.trim().isEmpty) {
      return 'Ingresa un monto';
    }

    final n = double.tryParse(v.trim());

    if (n == null) return 'Monto no válido';
    if (n <= 0) return 'El monto debe ser mayor a 0';

    if (max != null && n > max) {
      return 'No puede ser mayor a ${money(max)}';
    }

    return null;
  }
}
