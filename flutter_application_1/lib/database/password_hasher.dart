
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

class PasswordHasher {
  static const int _iteraciones = 210000;
  static const int _longitudSalt = 16;
  static const int _longitudHash = 32;

  /// Genera una contraseña protegida mediante PBKDF2-HMAC-SHA256.
  static String hashPassword(String password) {
    final random = Random.secure();

    final salt = List<int>.generate(
      _longitudSalt,
      (_) => random.nextInt(256),
    );

    final hash = _pbkdf2(
      utf8.encode(password),
      salt,
      _iteraciones,
      _longitudHash,
    );

    return 'pbkdf2_sha256'
        '\$$_iteraciones'
        '\$${base64.encode(salt)}'
        '\$${base64.encode(hash)}';
  }

  /// Comprueba si una contraseña coincide con su hash almacenado.
  static bool verifyPassword(String password, String storedHash) {
    try {
      final partes = storedHash.split(r'$');

      if (partes.length != 4 ||
          partes[0] != 'pbkdf2_sha256') {
        return false;
      }

      final iteraciones = int.parse(partes[1]);

      if (iteraciones <= 0 || iteraciones > 1000000) {
        return false;
      }

      final salt = base64.decode(partes[2]);
      final hashOriginal = base64.decode(partes[3]);

      if (salt.length < 16 ||
          hashOriginal.length != _longitudHash) {
        return false;
      }

      final hashCalculado = _pbkdf2(
        utf8.encode(password),
        salt,
        iteraciones,
        hashOriginal.length,
      );

      return _comparacionConstante(
        hashCalculado,
        hashOriginal,
      );
    } catch (_) {
      return false;
    }
  }

  /// Implementación de PBKDF2 utilizando HMAC-SHA256.
  static List<int> _pbkdf2(
    List<int> password,
    List<int> salt,
    int iteraciones,
    int longitud,
  ) {
    final hmac = Hmac(sha256, password);
    final resultado = <int>[];

    final bloques = (longitud / 32).ceil();

    for (int bloque = 1; bloque <= bloques; bloque++) {
      final contador = [
        (bloque >> 24) & 0xff,
        (bloque >> 16) & 0xff,
        (bloque >> 8) & 0xff,
        bloque & 0xff,
      ];

      final inicial = hmac.convert([
        ...salt,
        ...contador,
      ]).bytes;

      var u = inicial;
      final acumulado = Uint8List.fromList(inicial);

      for (int i = 1; i < iteraciones; i++) {
        u = hmac.convert(u).bytes;

        for (int j = 0; j < acumulado.length; j++) {
          acumulado[j] ^= u[j];
        }
      }

      resultado.addAll(acumulado);
    }

    return resultado.sublist(0, longitud);
  }

  /// Comparación de hashes en tiempo constante.
  static bool _comparacionConstante(
    List<int> a,
    List<int> b,
  ) {
    if (a.length != b.length) return false;

    int diferencia = 0;

    for (int i = 0; i < a.length; i++) {
      diferencia |= a[i] ^ b[i];
    }

    return diferencia == 0;
  }
}
