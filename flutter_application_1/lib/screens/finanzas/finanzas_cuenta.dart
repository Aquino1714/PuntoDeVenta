// MY BUSINESS – Finanzas y Mi cuenta
// ---------------------------------------------------------------
// Vive en lib/screens/finanzas/. La app lo usa desde el menú "Más"
// (FinanzasPage y MiCuentaPage, ver barra_navegacion.dart).
// ---------------------------------------------------------------
import 'package:material_ui/material_ui.dart';
import '../acceso/home_screen.dart';
import '../../database/auth_repository.dart';
import '../../database/finanzas_repository.dart';
import '../../database/sesion_usuario.dart';
import '../../database/business_repository.dart';

// ======================== COLORES ========================
const kPrimario = Color(0xFF6A1A28); // guinda
const kPrimarioOscuro = Color(0xFF4A111C);
const kPrimarioDegradado = Color(0xFF8A2A3C);
const kFondo = Color(0xFFF5ECDB); // fondo crema de las pantallas
const kOscuro = Color(0xFF12060A); // círculo seleccionado de la barra
const kIconoBarra = Colors.white; // pon kOscuro si prefieres íconos oscuros
const kTexto = Color(0xFF1F2937);
const kTextoSuave = Color(0xFF6B7280);
const kBorde = Color(0xFFE6DCC6);
const kVerde = Color(0xFF2E7D4F);
const kVerdeClaro = Color(0xFFDCEDE2);
const kRojo = Color(0xFF8B2E3A);
const kRojoClaro = Color(0xFFF3DDE0);
const kPrimarioClaro = Color(0xFFF3E4E7);
const kGrisClaro = Color(0xFFEDE5D3);

// ======================== UTILIDADES ========================
String dinero(double v) {
  final partes = v.abs().toStringAsFixed(2).split('.');
  final entero = partes[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (m) => ',',
  );
  return '\$$entero.${partes[1]}';
}

String fechaCorta(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} / ${d.month.toString().padLeft(2, '0')} / ${d.year}';

String horaActual() {
  final n = DateTime.now();
  final h = n.hour % 12 == 0 ? 12 : n.hour % 12;
  final m = n.minute.toString().padLeft(2, '0');
  return '$h:$m ${n.hour >= 12 ? 'p. m.' : 'a. m.'}';
}

const _meses = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

String mesActual() {
  final n = DateTime.now();
  return '${_meses[n.month - 1]} ${n.year}';
}

String iniciales(String nombre) {
  final p = nombre
      .trim()
      .split(RegExp(r'\s+'))
      .where((e) => e.isNotEmpty)
      .toList();
  if (p.isEmpty) return '?';
  if (p.length == 1) return p[0][0].toUpperCase();
  return (p[0][0] + p[1][0]).toUpperCase();
}

DateTimeRange _rangoDesdePeriodo(String periodo) {
  final ahora = DateTime.now();
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);
  switch (periodo) {
    case 'Hoy':
      return DateTimeRange(start: hoy, end: hoy);
    case 'Esta semana':
      final inicioSemana = hoy.subtract(Duration(days: hoy.weekday - 1));
      return DateTimeRange(start: inicioSemana, end: hoy);
    case 'Este año':
      return DateTimeRange(start: DateTime(ahora.year, 1, 1), end: hoy);
    case 'Este mes':
    default:
      return DateTimeRange(start: DateTime(ahora.year, ahora.month, 1), end: hoy);
  }
}

// ======================== MODELOS Y ESTADO ========================
class Movimiento {
  Movimiento(this.titulo, this.subtitulo, this.monto, this.ingreso);
  final String titulo;
  final String subtitulo;
  final double monto;
  final bool ingreso;
}

class Cuenta {
  Cuenta(this.id, this.nombre, this.detalle, this.icono, this.saldo);
  final int id;
  final String nombre;
  final String detalle;
  final IconData icono;
  double saldo;
}

class AppEstado extends ChangeNotifier {
  // Perfil
  String nombre = 'María José Saldaña';
  String correo = 'maria.saldana@correo.com';
  String telefono = '246 123 4567';
  String rol = 'Administrador';

  // Negocio
  String negocio = '*Nombre del negocio*';
  String giro = 'Abarrotes';
  String telNegocio = '246 123 4567';
  String direccion = 'Centro, Tlaxcala';

  // Finanzas
  String periodo = 'Este mes';
  double ingresos = 0;
  double egresos = 0;
  double saldoTotalDb = 0;

  final FinanzasRepository _finanzasRepo = FinanzasRepository();

  final List<Cuenta> cuentas = [];
  final List<Movimiento> movimientos = [];

  double get saldoTotal =>
      cuentas.isEmpty ? saldoTotalDb : cuentas.fold(0.0, (s, c) => s + c.saldo);

  Cuenta cuentaPorNombre(String n) => cuentas.firstWhere((c) => c.nombre == n);

  void cambiarPeriodo(String p) {
    periodo = p;
    notifyListeners();
    sincronizarFinanzas();
  }

  Future<void> sincronizarFinanzas({String? periodoOverride}) async {
    if (SesionUsuario.negocioId == null) return;
    final p = periodoOverride ?? periodo;
    final rango = _rangoDesdePeriodo(p);

    final resumen = await _finanzasRepo.obtenerResumenPeriodo(rango: rango);
    final cuentasDb = await _finanzasRepo.obtenerCuentas();

    ingresos = resumen.ingresos;
    egresos = resumen.egresos;
    saldoTotalDb = resumen.saldoTotal;

    cuentas
      ..clear()
      ..addAll(
        cuentasDb.map(
          (c) => Cuenta(
            c.id,
            c.nombre,
            c.tipo == 'efectivo' ? 'Cuenta principal' : 'Cuenta registrada',
            c.tipo == 'efectivo' ? Icons.attach_money : Icons.credit_card,
            c.saldoActual,
          ),
        ),
      );

    movimientos
      ..clear()
      ..addAll(
        resumen.movimientos.map(
          (m) => Movimiento(
            m.concepto,
            fechaCorta(m.fecha),
            m.monto,
            m.esIngreso,
          ),
        ),
      );

    notifyListeners();
  }

  Future<void> registrarIngreso(
    String concepto,
    String cuentaNombre,
    double monto, {
    DateTime? fecha,
    String? notas,
  }) async {
    final cuenta = cuentaPorNombre(cuentaNombre);
    final conceptoFinal = (notas != null && notas.trim().isNotEmpty)
        ? '$concepto · ${notas.trim()}'
        : concepto;

    await _finanzasRepo.registrarMovimiento(
      esIngreso: true,
      concepto: conceptoFinal,
      monto: monto,
      cuentaId: cuenta.id,
      fecha: fecha ?? DateTime.now(),
    );
    await sincronizarFinanzas();
  }

  /// Devuelve false si la cuenta no tiene saldo suficiente.
  Future<bool> registrarEgreso(
    String concepto,
    String cuentaNombre,
    double monto, {
    String? categoria,
    DateTime? fecha,
  }) async {
    final cuenta = cuentaPorNombre(cuentaNombre);
    if (cuenta.saldo < monto) return false;

    await _finanzasRepo.registrarMovimiento(
      esIngreso: false,
      concepto: concepto,
      monto: monto,
      cuentaId: cuenta.id,
      categoriaGastoNombre: categoria,
      fecha: fecha ?? DateTime.now(),
    );
    await sincronizarFinanzas();
    return true;
  }

  void registrarVenta(String concepto, String metodoPago, double monto) {
    final pago = metodoPago.toLowerCase();
    final aBanco = pago.contains('transfer') || pago.contains('tarjeta');
    if (cuentas.isEmpty) return;
    final destino = cuentas.firstWhere(
      (c) => aBanco
          ? c.nombre.toLowerCase().contains('banc')
          : c.nombre.toLowerCase().contains('efect'),
      orElse: () => cuentas.first,
    );
    registrarIngreso(concepto, destino.nombre, monto);
  }

  Future<void> agregarCuenta(String nombre, double saldo) async {
    await _finanzasRepo.agregarCuenta(
      nombre: nombre,
      saldoInicial: saldo,
      tipo: 'cuenta_bancaria',
    );
    await sincronizarFinanzas();
  }

  void guardarPerfil(String n, String c, String t, String r) {
    nombre = n;
    correo = c;
    telefono = t;
    rol = r;
    notifyListeners();
  }

  void guardarNegocio(String n, String g, String t, String d) {
    negocio = n;
    giro = g;
    telNegocio = t;
    direccion = d;
    notifyListeners();
  }
}

final estado = AppEstado();

/// Carga el perfil del usuario que tiene la sesión activa.
Future<void> cargarPerfilSesion() async {
  final usuarioId = SesionUsuario.usuarioId;

  if (usuarioId == null) {
    throw StateError('No hay una sesión activa.');
  }

  final perfil = await AuthRepository().obtenerPerfil(usuarioId: usuarioId);

  if (perfil == null) {
    throw StateError('No se encontró el perfil del usuario.');
  }

  final nombre = perfil['usuario_nombre']?.toString().trim() ?? '';

  final apellidoPaterno =
      perfil['usuario_apellido_paterno']?.toString().trim() ??
      perfil['usuario_apellido']?.toString().trim() ??
      '';

  final apellidoMaterno =
      perfil['usuario_apellido_materno']?.toString().trim() ?? '';

  final nombreCompleto = [
    nombre,
    apellidoPaterno,
    apellidoMaterno,
  ].where((parte) => parte.isNotEmpty).join(' ');

  final correo = perfil['usuario_correo']?.toString() ?? '';
  final telefono = perfil['usuario_telefono']?.toString() ?? '';

  final rol = SesionUsuario.rol == 'empleado' ? 'Empleado' : 'Administrador';

  SesionUsuario.nombre = nombreCompleto;
  SesionUsuario.correo = correo;

  estado.guardarPerfil(nombreCompleto, correo, telefono, rol);
}

// ======================== COMPONENTES BASE ========================
class Pantalla extends StatelessWidget {
  const Pantalla({
    super.key,
    required this.titulo,
    required this.hijo,
    this.atras = true,
  });
  final String titulo;
  final Widget hijo;
  final bool atras;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kFondo,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: atras
                        ? InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.maybePop(context),
                            child: Container(
                              decoration: const BoxDecoration(
                                color: kPrimario,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.keyboard_return,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          )
                        : null,
                  ),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: estado,
                      builder: (context, _) => Column(
                        children: [
                          Text(
                            estado.negocio,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: kPrimario,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            titulo,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: kPrimario,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Expanded(child: hijo),
          ],
        ),
      ),
    );
  }
}

class Tarjeta extends StatelessWidget {
  const Tarjeta({
    super.key,
    required this.hijo,
    this.padding = EdgeInsets.zero,
  });
  final Widget hijo;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorde),
      ),
      child: hijo,
    );
  }
}

class BotonPrincipal extends StatelessWidget {
  const BotonPrincipal({
    super.key,
    required this.texto,
    required this.alPresionar,
    this.flecha = false,
  });
  final String texto;
  final VoidCallback alPresionar;
  final bool flecha;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: alPresionar,
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimario,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: const StadiumBorder(),
        ),
        child: Row(
          children: [
            const SizedBox(width: 24),
            Expanded(
              child: Text(
                texto,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
            SizedBox(
              width: 24,
              child: flecha
                  ? const Icon(
                      Icons.arrow_forward,
                      color: Colors.white,
                      size: 24,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class BotonSecundario extends StatelessWidget {
  const BotonSecundario({
    super.key,
    required this.texto,
    required this.alPresionar,
  });
  final String texto;
  final VoidCallback alPresionar;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: OutlinedButton(
        onPressed: alPresionar,
        style: OutlinedButton.styleFrom(
          foregroundColor: kPrimario,
          side: const BorderSide(color: kPrimario, width: 1.5),
          shape: const StadiumBorder(),
        ),
        child: Text(
          texto,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
    );
  }
}

InputDecoration decoracion([String? pista]) {
  OutlineInputBorder borde(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c),
  );
  return InputDecoration(
    hintText: pista,
    hintStyle: const TextStyle(color: Color(0xFFB0B5BD), fontSize: 14),
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: borde(kBorde),
    enabledBorder: borde(kBorde),
    focusedBorder: borde(kPrimario),
  );
}

class Etiquetado extends StatelessWidget {
  const Etiquetado({super.key, required this.etiqueta, required this.hijo});
  final String etiqueta;
  final Widget hijo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: const TextStyle(fontSize: 12, color: kTextoSuave),
          ),
          const SizedBox(height: 6),
          hijo,
        ],
      ),
    );
  }
}

class Campo extends StatelessWidget {
  const Campo({
    super.key,
    required this.etiqueta,
    required this.controlador,
    this.pista,
    this.teclado,
    this.oculto = false,
  });
  final String etiqueta;
  final TextEditingController controlador;
  final String? pista;
  final TextInputType? teclado;
  final bool oculto;

  @override
  Widget build(BuildContext context) {
    return Etiquetado(
      etiqueta: etiqueta,
      hijo: TextField(
        controller: controlador,
        keyboardType: teclado,
        obscureText: oculto,
        decoration: decoracion(pista),
      ),
    );
  }
}

class Selector extends StatelessWidget {
  const Selector({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.opciones,
    required this.alCambiar,
  });
  final String etiqueta;
  final String valor;
  final List<String> opciones;
  final ValueChanged<String> alCambiar;

  @override
  Widget build(BuildContext context) {
    return Etiquetado(
      etiqueta: etiqueta,
      hijo: InputDecorator(
        decoration: decoracion(),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: opciones.contains(valor)
                ? valor
                : (opciones.isNotEmpty ? opciones.first : null),
            isExpanded: true,
            isDense: true,
            items: [
              for (final o in opciones)
                DropdownMenuItem(value: o, child: Text(o)),
            ],
            onChanged: (v) {
              if (v != null) alCambiar(v);
            },
          ),
        ),
      ),
    );
  }
}

class CampoFecha extends StatelessWidget {
  const CampoFecha({super.key, required this.fecha, required this.alCambiar});
  final DateTime fecha;
  final ValueChanged<DateTime> alCambiar;

  @override
  Widget build(BuildContext context) {
    return Etiquetado(
      etiqueta: 'Fecha',
      hijo: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final f = await showDatePicker(
            context: context,
            initialDate: fecha,
            firstDate: DateTime(2020),
            lastDate: DateTime(2100),
          );
          if (f != null) alCambiar(f);
        },
        child: InputDecorator(
          decoration: decoracion(),
          child: Text(fechaCorta(fecha)),
        ),
      ),
    );
  }
}

void aviso(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(texto), behavior: SnackBarBehavior.floating),
    );
}

Widget pantallaSinPermiso(BuildContext context, String titulo) {
  return Pantalla(
    titulo: titulo,
    hijo: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, color: kRojo, size: 56),
            const SizedBox(height: 16),
            const Text(
              'Acceso restringido',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: kTexto,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tu cuenta de empleado no tiene permiso para acceder a esta sección.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kTextoSuave),
            ),
            const SizedBox(height: 20),
            BotonPrincipal(
              texto: 'Regresar',
              alPresionar: () => Navigator.maybePop(context),
            ),
          ],
        ),
      ),
    ),
  );
}

class FilaMovimiento extends StatelessWidget {
  const FilaMovimiento({super.key, required this.m});
  final Movimiento m;

  @override
  Widget build(BuildContext context) {
    final color = m.ingreso ? kVerde : kRojo;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: m.ingreso ? kVerdeClaro : kRojoClaro,
            child: Icon(
              m.ingreso ? Icons.arrow_upward : Icons.arrow_downward,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.titulo,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: kTexto,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  m.subtitulo,
                  style: const TextStyle(fontSize: 12, color: kTextoSuave),
                ),
              ],
            ),
          ),
          Text(
            '${m.ingreso ? '+' : '-'} ${dinero(m.monto)}',
            style: TextStyle(fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

// ======================== FINANZAS ========================
class FinanzasPage extends StatefulWidget {
  const FinanzasPage({super.key});

  @override
  State<FinanzasPage> createState() => _FinanzasPageState();
}

class _FinanzasPageState extends State<FinanzasPage> {
  @override
  void initState() {
    super.initState();
    if (SesionUsuario.esAdministrador) {
      estado.sincronizarFinanzas();
    }
  }

  void _elegirPeriodo(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final p in ['Hoy', 'Esta semana', 'Este mes', 'Este año'])
              ListTile(
                title: Text(p),
                trailing: p == estado.periodo
                    ? const Icon(Icons.check, color: kPrimario)
                    : null,
                onTap: () {
                  estado.cambiarPeriodo(p);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!SesionUsuario.esAdministrador) {
      return pantallaSinPermiso(context, 'Finanzas');
    }

    return ListenableBuilder(
      listenable: estado,
      builder: (context, _) {
        final recientes = estado.movimientos.take(3).toList();

        return Pantalla(
          titulo: 'Finanzas',
          atras: Navigator.canPop(context),
          hijo: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _tarjetaSaldo(),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Resumen del periodo',
                          style: TextStyle(fontSize: 12, color: kTextoSuave),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          mesActual(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: kTexto,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _elegirPeriodo(context),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Periodo: ',
                          style: TextStyle(fontSize: 13, color: kTextoSuave),
                        ),
                        Text(
                          estado.periodo,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: kTexto,
                          ),
                        ),
                        const Icon(
                          Icons.arrow_drop_down,
                          size: 20,
                          color: kTexto,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              BotonPrincipal(
                texto: 'Registrar ingreso',
                flecha: true,
                alPresionar: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const RegistrarMovimientoPage(ingreso: true),
                    ),
                  );
                  await estado.sincronizarFinanzas();
                },
              ),
              const SizedBox(height: 12),
              BotonPrincipal(
                texto: 'Registrar egreso',
                flecha: true,
                alPresionar: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const RegistrarMovimientoPage(ingreso: false),
                    ),
                  );
                  await estado.sincronizarFinanzas();
                },
              ),
              const SizedBox(height: 12),
              BotonPrincipal(
                texto: 'Ver cuentas',
                flecha: true,
                alPresionar: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MisCuentasPage()),
                  );
                  await estado.sincronizarFinanzas();
                },
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Movimientos recientes',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: kTexto,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MovimientosPage(),
                      ),
                    ),
                    child: const Text(
                      'Ver todos',
                      style: TextStyle(
                        color: kPrimario,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Tarjeta(
                hijo: Column(
                  children: [
                    for (var i = 0; i < recientes.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: kBorde),
                      FilaMovimiento(m: recientes[i]),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _tarjetaSaldo() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kPrimarioDegradado, kPrimarioOscuro],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x336A1A28),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white,
                size: 22,
              ),
              SizedBox(width: 10),
              Text(
                'Saldo total',
                style: TextStyle(color: Colors.white, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            dinero(estado.saldoTotal),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Actualizado hoy, ${horaActual()}',
            style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12),
          ),
          const SizedBox(height: 14),
          const Divider(color: Color(0x44FFFFFF), height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _resumen(
                  Icons.arrow_upward,
                  kVerde,
                  kVerdeClaro,
                  'Ingresos',
                  estado.ingresos,
                ),
              ),
              Expanded(
                child: _resumen(
                  Icons.arrow_downward,
                  kRojo,
                  kRojoClaro,
                  'Egresos',
                  estado.egresos,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _resumen(IconData i, Color c, Color f, String t, double v) {
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: f,
          child: Icon(i, color: c, size: 18),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t, style: const TextStyle(color: Colors.white, fontSize: 12)),
            Text(
              dinero(v),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ======================== MOVIMIENTOS (VER TODOS) ========================
class MovimientosPage extends StatefulWidget {
  const MovimientosPage({super.key});

  @override
  State<MovimientosPage> createState() => _MovimientosPageState();
}

class _MovimientosPageState extends State<MovimientosPage> {
  @override
  void initState() {
    super.initState();
    estado.sincronizarFinanzas();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: estado,
      builder: (context, _) => Pantalla(
        titulo: 'Movimientos',
        hijo: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Tarjeta(
              hijo: Column(
                children: [
                  for (var i = 0; i < estado.movimientos.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: kBorde),
                    FilaMovimiento(m: estado.movimientos[i]),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================== REGISTRAR INGRESO / EGRESO ========================
class RegistrarMovimientoPage extends StatefulWidget {
  const RegistrarMovimientoPage({super.key, required this.ingreso});
  final bool ingreso;

  @override
  State<RegistrarMovimientoPage> createState() =>
      _RegistrarMovimientoPageState();
}

class _RegistrarMovimientoPageState extends State<RegistrarMovimientoPage> {
  final _monto = TextEditingController();
  final _concepto = TextEditingController();
  final _notas = TextEditingController();
  late String _cuenta =
      estado.cuentas.isNotEmpty ? estado.cuentas.first.nombre : 'Efectivo';
  String _categoria = 'Gastos operativos';
  DateTime _fecha = DateTime.now();
  bool _guardando = false;

  static const _categorias = [
    'Gastos operativos',
    'Inventario',
    'Servicios',
    'Nómina',
    'Otros',
  ];

  @override
  void initState() {
    super.initState();
    if (estado.cuentas.isEmpty) {
      estado.sincronizarFinanzas().then((_) {
        if (!mounted || estado.cuentas.isEmpty) return;
        setState(() => _cuenta = estado.cuentas.first.nombre);
      });
    }
  }

  @override
  void dispose() {
    _monto.dispose();
    _concepto.dispose();
    _notas.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    final concepto = _concepto.text.trim();
    final monto = double.tryParse(_monto.text.trim().replaceAll(',', '.'));

    if (concepto.isEmpty) {
      aviso(context, 'Escribe el concepto del movimiento');
      return;
    }

    if (monto == null || monto <= 0) {
      aviso(context, 'Ingresa un monto válido');
      return;
    }

    setState(() => _guardando = true);

    try {
      if (widget.ingreso) {
        await estado.registrarIngreso(
          concepto,
          _cuenta,
          monto,
          fecha: _fecha,
          notas: _notas.text,
        );
      } else {
        final registrado = await estado.registrarEgreso(
          concepto,
          _cuenta,
          monto,
          categoria: _categoria,
          fecha: _fecha,
        );

        if (!registrado) {
          if (!mounted) return;
          setState(() => _guardando = false);
          aviso(context, 'No hay saldo suficiente en esta cuenta');
          return;
        }
      }

      if (!mounted) return;
      Navigator.pop(context);
      aviso(
        context,
        widget.ingreso
            ? 'Ingreso registrado correctamente'
            : 'Egreso registrado correctamente',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      aviso(context, e.toString().replaceFirst('Bad state: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ingreso = widget.ingreso;
    final nombres = estado.cuentas.isNotEmpty
        ? estado.cuentas.map((c) => c.nombre).toList()
        : ['Efectivo', 'Cuenta bancaria'];

    return Pantalla(
      titulo: ingreso ? 'Registrar ingreso' : 'Registrar egreso',
      hijo: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24),
            decoration: BoxDecoration(
              color: ingreso ? kPrimarioClaro : kGrisClaro,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: SizedBox(
                width: 220,
                child: TextField(
                  controller: _monto,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: ingreso ? kPrimario : kTexto,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    prefixText: '\$ ',
                    prefixStyle: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: ingreso ? kPrimario : kTexto,
                    ),
                    hintText: '0.00',
                    hintStyle: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: ingreso
                          ? const Color(0xFFC99AA3)
                          : const Color(0xFF9CA3AF),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Campo(
            etiqueta: 'Concepto',
            controlador: _concepto,
            pista: ingreso ? 'Ej. Venta del día' : 'Ej. Pago de servicios',
          ),
          if (!ingreso)
            Selector(
              etiqueta: 'Categoría',
              valor: _categoria,
              opciones: _categorias,
              alCambiar: (v) => setState(() => _categoria = v),
            ),
          Selector(
            etiqueta: ingreso ? 'Cuenta de destino' : 'Cuenta de origen',
            valor: _cuenta,
            opciones: nombres,
            alCambiar: (v) => setState(() => _cuenta = v),
          ),
          CampoFecha(
            fecha: _fecha,
            alCambiar: (f) => setState(() => _fecha = f),
          ),
          if (ingreso)
            Campo(
              etiqueta: 'Notas (opcional)',
              controlador: _notas,
              pista: 'Agrega una descripción',
            ),
          const SizedBox(height: 6),
          BotonPrincipal(
            texto: _guardando
                ? 'Guardando...'
                : (ingreso ? 'Registrar ingreso' : 'Registrar egreso'),
            alPresionar: _guardando ? () {} : _guardar,
          ),
        ],
      ),
    );
  }
}

// ======================== MIS CUENTAS ========================
class MisCuentasPage extends StatefulWidget {
  const MisCuentasPage({super.key});

  @override
  State<MisCuentasPage> createState() => _MisCuentasPageState();
}

class _MisCuentasPageState extends State<MisCuentasPage> {
  @override
  void initState() {
    super.initState();
    estado.sincronizarFinanzas();
  }

  Future<void> _agregar(BuildContext context) async {
    final datos = await showDialog<(String, double)>(
      context: context,
      builder: (_) => const _DialogoNuevaCuenta(),
    );
    if (datos == null || !context.mounted) return;
    try {
      await estado.agregarCuenta(datos.$1, datos.$2);
    } catch (e) {
      if (!context.mounted) return;
      aviso(context, e.toString().replaceFirst('Bad state: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: estado,
      builder: (context, _) => Pantalla(
        titulo: 'Mis cuentas',
        hijo: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [kPrimarioDegradado, kPrimarioOscuro],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Saldo disponible',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dinero(estado.saldoTotal),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'En todas tus cuentas',
                    style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Cuentas registradas',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: kTextoSuave,
              ),
            ),
            const SizedBox(height: 10),
            Tarjeta(
              hijo: Column(
                children: [
                  for (var i = 0; i < estado.cuentas.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: kBorde),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: kPrimarioClaro,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              estado.cuentas[i].icono,
                              color: kPrimario,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  estado.cuentas[i].nombre,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: kTexto,
                                  ),
                                ),
                                Text(
                                  estado.cuentas[i].detalle,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: kTextoSuave,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            dinero(estado.cuentas[i].saldo),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: kTexto,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: () => _agregar(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kPrimario,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: kPrimario),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  '+ Agregar nueva cuenta',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogoNuevaCuenta extends StatefulWidget {
  const _DialogoNuevaCuenta();

  @override
  State<_DialogoNuevaCuenta> createState() => _DialogoNuevaCuentaState();
}

class _DialogoNuevaCuentaState extends State<_DialogoNuevaCuenta> {
  final TextEditingController _nombre = TextEditingController();
  final TextEditingController _saldo = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _saldo.dispose();
    super.dispose();
  }

  void _guardar() {
    final nombre = _nombre.text.trim();

    if (nombre.isEmpty) {
      setState(() => _error = 'Escribe el nombre de la cuenta');
      return;
    }

    final repetida = estado.cuentas.any(
      (c) => c.nombre.toLowerCase() == nombre.toLowerCase(),
    );

    if (repetida) {
      setState(() => _error = 'Ya existe una cuenta con ese nombre');
      return;
    }

    final saldo = double.tryParse(_saldo.text.trim().replaceAll(',', '.')) ?? 0;

    if (saldo < 0) {
      setState(() => _error = 'El saldo no puede ser negativo');
      return;
    }

    Navigator.pop(context, (nombre, saldo));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Agregar nueva cuenta'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nombre,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              if (_error != null) {
                setState(() => _error = null);
              }
            },
            decoration: decoracion('Nombre de la cuenta')
                .copyWith(errorText: _error),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _saldo,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: decoracion('Saldo inicial'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _guardar, child: const Text('Agregar')),
      ],
    );
  }
}

// ======================== MI CUENTA ========================
class MiCuentaPage extends StatefulWidget {
  const MiCuentaPage({super.key});

  @override
  State<MiCuentaPage> createState() => _MiCuentaPageState();
}

class _MiCuentaPageState extends State<MiCuentaPage> {
  bool _cargando = true;
  String? _error;

  void _ir(BuildContext context, Widget pagina) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => pagina));
  }

  @override
  void initState() {
    super.initState();
    _cargarPerfil();
  }

  Future<void> _cargarPerfil() async {
    try {
      await cargarPerfilSesion();

      if (!mounted) return;

      setState(() {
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

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Pantalla(
        titulo: 'Mi cuenta',
        atras: true,
        hijo: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Pantalla(
        titulo: 'Mi cuenta',
        atras: true,
        hijo: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 40, color: Colors.red),
                const SizedBox(height: 12),
                const Text('No se pudo cargar tu perfil'),
                const SizedBox(height: 8),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                BotonPrincipal(
                  texto: 'Reintentar',
                  alPresionar: () {
                    setState(() {
                      _cargando = true;
                      _error = null;
                    });
                    _cargarPerfil();
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListenableBuilder(
      listenable: estado,
      builder: (context, _) => Pantalla(
        titulo: 'Mi cuenta',
        atras: true,
        hijo: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 8),
            Center(
              child: CircleAvatar(
                radius: 42,
                backgroundColor: kPrimario,
                child: Text(
                  iniciales(estado.nombre),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                estado.nombre,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: kTexto,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: kPrimarioClaro,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  estado.rol,
                  style: const TextStyle(
                    fontSize: 11,
                    color: kPrimario,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                estado.correo,
                style: const TextStyle(fontSize: 12, color: kTextoSuave),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Configuración de cuenta',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: kTextoSuave,
              ),
            ),
            const SizedBox(height: 10),
            BotonPrincipal(
              texto: 'Información personal',
              flecha: true,
              alPresionar: () => _ir(context, const InfoPersonalPage()),
            ),
            const SizedBox(height: 12),
            if (SesionUsuario.esAdministrador) ...[
              BotonPrincipal(
                texto: 'Mi negocio',
                flecha: true,
                alPresionar: () => _ir(context, const MiNegocioPage()),
              ),
              const SizedBox(height: 12),
            ],
            BotonPrincipal(
              texto: 'Seguridad',
              flecha: true,
              alPresionar: () => _ir(context, const SeguridadPage()),
            ),
            const SizedBox(height: 20),
            if (SesionUsuario.esAdministrador) ...[
              const Text(
                'Administración',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: kTextoSuave,
                ),
              ),
              const SizedBox(height: 10),
              BotonPrincipal(
                texto: 'Finanzas',
                flecha: true,
                alPresionar: () => _ir(context, const FinanzasPage()),
              ),
              const SizedBox(height: 12),
            ],
            BotonSecundario(
              texto: 'Cerrar sesión',
              alPresionar: () => _ir(context, const CerrarSesionPage()),
            ),
            const SizedBox(height: 14),
            const Center(
              child: Text(
                'MY BUSINESS · Versión 1.0.0',
                style: TextStyle(fontSize: 10, color: kTextoSuave),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ======================== INFORMACIÓN PERSONAL ========================
class InfoPersonalPage extends StatefulWidget {
  const InfoPersonalPage({super.key});

  @override
  State<InfoPersonalPage> createState() => _InfoPersonalPageState();
}

class _InfoPersonalPageState extends State<InfoPersonalPage> {
  final _nombre = TextEditingController(text: estado.nombre);
  final _correo = TextEditingController(text: estado.correo);
  final _telefono = TextEditingController(text: estado.telefono);

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _telefono.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final nombre = _nombre.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final correo = _correo.text.trim().toLowerCase();
    final telefono = _telefono.text.trim();

    if (nombre.isEmpty) {
      aviso(context, 'Escribe tu nombre completo');
      return;
    }

    final partesNombre = nombre.split(' ');
    if (partesNombre.length < 2) {
      aviso(context, 'Ingresa tu nombre y al menos un apellido');
      return;
    }

    final nombreValido = RegExp(
      r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+(?:[ '-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$",
    );
    if (!nombreValido.hasMatch(nombre)) {
      aviso(context, 'El nombre solo debe contener letras y espacios');
      return;
    }

    final correoValido = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    if (correo.isEmpty) {
      aviso(context, 'Escribe tu correo electrónico');
      return;
    }
    if (!correoValido.hasMatch(correo)) {
      aviso(context, 'Ingresa un correo electrónico válido');
      return;
    }

    final telefonoLimpio = telefono.replaceAll(RegExp(r'\D'), '');
    if (telefonoLimpio.length != 10) {
      aviso(context, 'El teléfono debe contener exactamente 10 dígitos');
      return;
    }

    final usuarioId = SesionUsuario.usuarioId;
    if (usuarioId == null) {
      aviso(context, 'No hay una sesión de usuario activa');
      return;
    }

    try {
      await AuthRepository().actualizarPerfil(
        usuarioId: usuarioId,
        nombreCompleto: nombre,
        correo: correo,
        telefono: telefonoLimpio,
      );

      SesionUsuario.nombre = nombre;
      SesionUsuario.correo = correo;

      estado.guardarPerfil(nombre, correo, telefonoLimpio, estado.rol);

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Cambios guardados correctamente'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      aviso(context, e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Pantalla(
      titulo: 'Información personal',
      hijo: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: kPrimario,
                  child: Text(
                    iniciales(estado.nombre),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onTap: () => aviso(context, 'Cambiar foto (pendiente)'),
                    child: const CircleAvatar(
                      radius: 11,
                      backgroundColor: kTexto,
                      child: Icon(Icons.add, color: Colors.white, size: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Campo(etiqueta: 'Nombre completo', controlador: _nombre),
          Campo(
            etiqueta: 'Correo electrónico',
            controlador: _correo,
            teclado: TextInputType.emailAddress,
          ),
          Campo(
            etiqueta: 'Teléfono',
            controlador: _telefono,
            teclado: TextInputType.phone,
          ),
          Etiquetado(
            etiqueta: 'Rol',
            hijo: InputDecorator(
              decoration: decoracion(),
              child: Text(estado.rol),
            ),
          ),
          const SizedBox(height: 6),
          BotonPrincipal(texto: 'Guardar cambios', alPresionar: _guardar),
        ],
      ),
    );
  }
}

// ======================== MI NEGOCIO ========================
class MiNegocioPage extends StatefulWidget {
  const MiNegocioPage({super.key});

  @override
  State<MiNegocioPage> createState() => _MiNegocioPageState();
}

class _MiNegocioPageState extends State<MiNegocioPage> {
  final _nombre = TextEditingController();
  final _giro = TextEditingController();
  final _telefono = TextEditingController();
  final _direccion = TextEditingController();

  final _businessRepository = BusinessRepository();

  bool _cargando = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargarNegocio();
  }

  @override
  void dispose() {
    _nombre.dispose();
    _giro.dispose();
    _telefono.dispose();
    _direccion.dispose();
    super.dispose();
  }

  Future<void> _cargarNegocio() async {
    final usuarioId = SesionUsuario.usuarioId;
    final negocioId = SesionUsuario.negocioId;

    if (usuarioId == null || negocioId == null) {
      if (mounted) {
        setState(() => _cargando = false);
        aviso(context, 'No se encontró el negocio de la sesión actual');
      }
      return;
    }

    try {
      final negocios = await _businessRepository.obtenerNegocios(usuarioId);

      final negocio = negocios.cast().firstWhere(
        (elemento) => elemento['negocio_id'] == negocioId,
        orElse: () => <String, Object?>{},
      );

      if (negocio.isEmpty) {
        throw StateError(
          'No se encontró el negocio o no pertenece a tu cuenta.',
        );
      }

      final nombre = negocio['negocio_nombre_comercial'] as String? ?? '';
      final giro = negocio['negocio_giro'] as String? ?? '';
      final telefono = negocio['negocio_telefono'] as String? ?? '';
      final direccion = negocio['negocio_direccion'] as String? ?? '';

      if (!mounted) return;

      _nombre.text = nombre;
      _giro.text = giro;
      _telefono.text = telefono;
      _direccion.text = direccion;

      estado.guardarNegocio(nombre, giro, telefono, direccion);

      setState(() => _cargando = false);
    } catch (e) {
      if (!mounted) return;

      setState(() => _cargando = false);
      aviso(context, e.toString().replaceFirst('Bad state: ', ''));
    }
  }

  Future<void> _guardar() async {
    if (_guardando) return;

    final nombre = _nombre.text.trim();
    final giro = _giro.text.trim();
    final telefono = _telefono.text.trim();
    final direccion = _direccion.text.trim();

    if (nombre.isEmpty) {
      aviso(context, 'Escribe el nombre comercial');
      return;
    }

    if (giro.isEmpty) {
      aviso(context, 'Escribe el giro del negocio');
      return;
    }

    final usuarioId = SesionUsuario.usuarioId;
    final negocioId = SesionUsuario.negocioId;

    if (usuarioId == null || negocioId == null) {
      aviso(context, 'No hay un negocio asociado a la sesión actual');
      return;
    }

    setState(() => _guardando = true);

    try {
      final filas = await _businessRepository.actualizarDatosBasicos(
        negocioId: negocioId,
        usuarioId: usuarioId,
        nombre: nombre,
        giro: giro,
        telefono: telefono,
        direccion: direccion,
      );

      if (filas == 0) {
        throw StateError('No se pudieron guardar los cambios.');
      }

      estado.guardarNegocio(nombre, giro, telefono, direccion);

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Negocio actualizado correctamente'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      aviso(context, e.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Pantalla(
      titulo: 'Mi negocio',
      hijo: _cargando
          ? const Center(child: CircularProgressIndicator(color: kPrimario))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: kPrimarioClaro,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      color: kPrimario,
                      size: 32,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Campo(etiqueta: 'Nombre comercial', controlador: _nombre),
                Campo(etiqueta: 'Giro del negocio', controlador: _giro),
                Campo(
                  etiqueta: 'Teléfono',
                  controlador: _telefono,
                  teclado: TextInputType.phone,
                ),
                Campo(etiqueta: 'Dirección', controlador: _direccion),
                const SizedBox(height: 6),
                BotonPrincipal(
                  texto: _guardando ? 'Guardando...' : 'Guardar cambios',
                  alPresionar: _guardando ? () {} : _guardar,
                ),
              ],
            ),
    );
  }
}

// ======================== SEGURIDAD ========================
class SeguridadPage extends StatefulWidget {
  const SeguridadPage({super.key});

  @override
  State<SeguridadPage> createState() => _SeguridadPageState();
}

class _SeguridadPageState extends State<SeguridadPage> {
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _confirmar = TextEditingController();

  bool _guardando = false;

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _confirmar.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando) return;

    final actual = _actual.text;
    final nueva = _nueva.text;
    final confirmar = _confirmar.text;

    if (actual.isEmpty) {
      aviso(context, 'Escribe tu contraseña actual');
      return;
    }

    if (nueva.length < 8) {
      aviso(context, 'Mínimo 8 caracteres');
      return;
    }

    if (!RegExp(r'[A-Z]').hasMatch(nueva)) {
      aviso(context, 'Agrega una letra mayúscula');
      return;
    }

    if (!RegExp(r'[a-z]').hasMatch(nueva)) {
      aviso(context, 'Agrega una letra minúscula');
      return;
    }

    if (!RegExp(r'[0-9]').hasMatch(nueva)) {
      aviso(context, 'Agrega un número');
      return;
    }

    if (confirmar.isEmpty) {
      aviso(context, 'Confirma tu contraseña');
      return;
    }

    if (nueva != confirmar) {
      aviso(context, 'Las contraseñas no coinciden');
      return;
    }

    final usuarioId = SesionUsuario.usuarioId;
    if (usuarioId == null) {
      aviso(context, 'No se encontró la sesión del usuario');
      return;
    }

    setState(() => _guardando = true);

    try {
      await AuthRepository().cambiarPassword(
        usuarioId: usuarioId,
        passwordActual: actual,
        passwordNueva: nueva,
      );

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Contraseña actualizada correctamente'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      aviso(context, e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Pantalla(
      titulo: 'Seguridad',
      hijo: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Campo(
            etiqueta: 'Contraseña actual',
            controlador: _actual,
            oculto: true,
          ),
          Campo(
            etiqueta: 'Nueva contraseña',
            controlador: _nueva,
            oculto: true,
          ),
          Campo(
            etiqueta: 'Confirmar nueva contraseña',
            controlador: _confirmar,
            oculto: true,
          ),
          const SizedBox(height: 6),
          BotonPrincipal(
            texto: _guardando ? 'Guardando...' : 'Guardar contraseña',
            alPresionar: _guardando ? () {} : _guardar,
          ),
        ],
      ),
    );
  }
}

// ======================== CERRAR SESIÓN ========================
class CerrarSesionPage extends StatelessWidget {
  const CerrarSesionPage({super.key});

  void _cerrarSesion(BuildContext context) {
    SesionUsuario.cerrar();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const SesionCerradaPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Pantalla(
      titulo: 'Cerrar sesión',
      hijo: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: kPrimarioClaro,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.logout, color: kPrimario, size: 34),
            ),
            const SizedBox(height: 20),
            const Text(
              '¿Deseas cerrar sesión?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: kTexto,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tendrás que ingresar nuevamente tus datos para acceder a MY BUSINESS.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: kTextoSuave),
            ),
            const SizedBox(height: 28),
            BotonPrincipal(
              texto: 'Sí, cerrar sesión',
              alPresionar: () => _cerrarSesion(context),
            ),
            const SizedBox(height: 10),
            BotonSecundario(
              texto: 'Cancelar',
              alPresionar: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

class SesionCerradaPage extends StatelessWidget {
  const SesionCerradaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: kPrimario,
                size: 64,
              ),
              const SizedBox(height: 16),
              const Text(
                'Sesión cerrada',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 24),
              BotonPrincipal(
                texto: 'Iniciar sesión',
                alPresionar: () => Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                  (_) => false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}