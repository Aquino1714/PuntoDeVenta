class SesionUsuario {
  SesionUsuario._();

  static int? usuarioId;
  static int? negocioId;
  static String nombre = '';
  static String correo = '';
  static String rol = '';

  static bool get haySesion => usuarioId != null;

  static bool get esAdministrador {
    final rolNormalizado = rol.trim().toLowerCase();
    return rolNormalizado == 'admin' || rolNormalizado == 'administrador';
  }

  static bool get esEmpleado => rol.trim().toLowerCase() == 'empleado';

  static void iniciar({
    required int id,
    required String nombreUsuario,
    required String correoUsuario,
    required String rolUsuario,
    int? idNegocio,
  }) {
    usuarioId = id;
    negocioId = idNegocio;
    nombre = nombreUsuario;
    correo = correoUsuario;

    final rolNormalizado = rolUsuario.trim().toLowerCase();

    if (rolNormalizado == 'admin' || rolNormalizado == 'administrador') {
      rol = 'administrador';
    } else if (rolNormalizado == 'empleado') {
      rol = 'empleado';
    } else {
      rol = rolNormalizado;
    }
  }

  static void seleccionarNegocio(int id) {
    negocioId = id;
  }

  static void cerrar() {
    usuarioId = null;
    negocioId = null;
    nombre = '';
    correo = '';
    rol = '';
  }
}
