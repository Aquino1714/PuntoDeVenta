
class SesionUsuario {
  SesionUsuario._();

  static int? usuarioId;
  static int? negocioId;
  static String nombre = '';
  static String correo = '';
  static String rol = '';

  static bool get haySesion => usuarioId != null;

  static bool get esAdministrador => rol == 'administrador';

  static bool get esEmpleado => rol == 'empleado';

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
    rol = rolUsuario;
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
