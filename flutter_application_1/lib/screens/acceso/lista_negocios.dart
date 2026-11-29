import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../colors/colors.dart';
import '../../database/business_repository.dart';
import '../../database/sesion_usuario.dart';
import '../../widgets/barra_navegacion.dart' show nombreNegocioActual;
import '../../widgets/sheet_handle.dart';
import '../negocio/screen5.dart';

// ============================================================
// VALIDACIONES DE NEGOCIO
// ============================================================

String? validarNombreNegocio(String valor) {
  final nombre = valor.trim();

  if (nombre.isEmpty) return 'El nombre comercial es obligatorio.';
  if (nombre.length < 2) return 'Escribe al menos 2 caracteres.';
  if (nombre.length > 80) return 'Máximo 80 caracteres.';

  if (!RegExp(
    r"^[\p{L}\p{M}0-9][\p{L}\p{M}0-9 .,'&()\-]*$",
    unicode: true,
  ).hasMatch(nombre)) {
    return 'El nombre contiene caracteres no permitidos.';
  }

  return null;
}

String? validarTelefonoNegocio(String valor) {
  final telefono = valor.trim();

  if (telefono.isEmpty) return null;

  if (!RegExp(r'^\d{10}$').hasMatch(telefono)) {
    return 'El teléfono debe contener exactamente 10 dígitos.';
  }

  return null;
}

String? validarCorreoNegocio(String valor) {
  final correo = valor.trim();

  if (correo.isEmpty) return null;
  if (correo.length > 254) return 'El correo es demasiado largo.';

  final regex = RegExp(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$",
  );

  if (!regex.hasMatch(correo)) {
    return 'Escribe un correo electrónico válido.';
  }

  return null;
}

String? validarRfcNegocio(String valor) {
  final rfc = valor.trim().toUpperCase();

  if (rfc.isEmpty) return null;

  final regex = RegExp(r'^(?:[A-ZÑ&]{3}|[A-ZÑ&]{4})\d{6}[A-Z0-9]{3}$');

  if (!regex.hasMatch(rfc)) {
    return 'RFC inválido. Verifica su estructura y longitud.';
  }

  final fecha = rfc.substring(rfc.length - 9, rfc.length - 3);
  final anio = int.parse(fecha.substring(0, 2));
  final mes = int.parse(fecha.substring(2, 4));
  final dia = int.parse(fecha.substring(4, 6));

  final fechaValida = DateTime(2000 + anio, mes, dia);

  if (fechaValida.year != 2000 + anio ||
      fechaValida.month != mes ||
      fechaValida.day != dia) {
    return 'La fecha incluida en el RFC no es válida.';
  }

  return null;
}

String? validarDireccionNegocio(String valor) {
  final direccion = valor.trim();

  // La dirección es opcional.
  if (direccion.isEmpty) return null;

  if (direccion.length < 10) {
    return 'Escribe una dirección más completa (mínimo 10 caracteres).';
  }

  if (direccion.length > 150) {
    return 'La dirección no puede superar 150 caracteres.';
  }

  if (RegExp(r'[\x00-\x1F\x7F]').hasMatch(direccion)) {
    return 'La dirección contiene caracteres no permitidos.';
  }

  // Debe contener letras.
  if (!RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑ]').hasMatch(direccion)) {
    return 'La dirección debe contener letras.';
  }

  // Evita direcciones formadas por palabras demasiado cortas.
  final palabras = direccion
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((palabra) => palabra.isNotEmpty)
      .toList();

  if (palabras.every((palabra) => palabra.length <= 2)) {
    return 'Escribe una dirección más descriptiva.';
  }

  return null;
}

// ============================================================
// PANTALLA PRINCIPAL
// ============================================================

class Screen4 extends StatefulWidget {
  final int usuarioId;

  const Screen4({super.key, required this.usuarioId});

  @override
  State<Screen4> createState() => _Screen4State();
}

class _Screen4State extends State<Screen4> {
  final TextEditingController _searchController = TextEditingController();
  final BusinessRepository _businessRepository = BusinessRepository();

  final List<_Business> _negociosActivos = [];
  final List<_Business> _negociosInactivos = [];

  bool _mostrarActivos = true;
  bool _cargando = true;

  _Notice? _notice;
  Timer? _noticeTimer;

  List<_Business> get _listaActual =>
      _mostrarActivos ? _negociosActivos : _negociosInactivos;

  List<_Business> get _filtered {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return _listaActual;

    return _listaActual
        .where((negocio) => negocio.name.toLowerCase().contains(query))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _cargarNegocios();
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _cargarNegocios() async {
    if (mounted) setState(() => _cargando = true);

    try {
      final registros = await _businessRepository.obtenerNegocios(
        widget.usuarioId,
      );

      final activos = <_Business>[];
      final inactivos = <_Business>[];

      for (final registro in registros) {
        final negocio = _Business.fromDatabase(registro);
        (negocio.activo ? activos : inactivos).add(negocio);
      }

      if (!mounted) return;

      setState(() {
        _negociosActivos
          ..clear()
          ..addAll(activos);

        _negociosInactivos
          ..clear()
          ..addAll(inactivos);

        _cargando = false;
      });
    } on StateError catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Ocurrió un error inesperado al guardar el negocio.');
    }
  }

  void _showNotice(String name, String message) {
    _noticeTimer?.cancel();

    setState(() {
      _notice = _Notice(name: name, message: message);
    });

    _noticeTimer = Timer(const Duration(seconds: 4), _hideNotice);
  }

  void _hideNotice() {
    _noticeTimer?.cancel();

    if (mounted) {
      setState(() => _notice = null);
    }
  }

  Future<void> _openBusinessForm({_Business? original}) async {
    final requiredData = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RegisterBusinessSheet(initial: original),
    );

    if (requiredData == null || !mounted) return;

    final optionalData = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OptionalBusinessSheet(
        initial: original,
        initialActivo: requiredData['activo'] != '0',
      ),
    );

    if (!mounted) return;

    final data = optionalData != null
        ? {...requiredData, ...optionalData}
        : {...?original?.toFormMap(), ...requiredData};

    final nombre = data['nombre']?.trim() ?? '';
    final giro = data['giro']?.trim() ?? '';
    final telefono = data['telefono']?.trim() ?? '';
    final activo = data['activo'] != '0';

    final telefonoCapturado = telefono
        .replaceFirst(RegExp(r'^\+52\s*'), '')
        .replaceAll(RegExp(r'\D'), '');

    final error =
        validarNombreNegocio(nombre) ??
        validarTelefonoNegocio(telefonoCapturado) ??
        validarCorreoNegocio(data['correo'] ?? '') ??
        validarRfcNegocio(data['rfc'] ?? '') ??
        validarDireccionNegocio(data['direccion'] ?? '');

    if (error != null) {
      _showError(error);
      return;
    }

    if (original != null && original.esPrincipal && !activo) {
      _showError(
        'No puedes desactivar el negocio principal. '
        'Primero cambia cuál negocio será el principal.',
      );
      return;
    }

    try {
      if (original == null) {
        await _businessRepository.registrarNegocio(
          usuarioId: widget.usuarioId,
          nombre: nombre,
          giro: giro,
          telefono: telefono,
          activo: activo,
          correo: data['correo'],
          direccion: data['direccion'],
          rfc: data['rfc'],
          logo: data['logo'],
        );
      } else {
        await _businessRepository.actualizarNegocio(
          negocioId: original.id,
          usuarioId: widget.usuarioId,
          nombre: nombre,
          giro: giro,
          telefono: telefono,
          activo: activo,
          correo: data['correo'],
          direccion: data['direccion'],
          rfc: data['rfc'],
          logo: data['logo'],
        );
      }

      await _cargarNegocios();

      if (!mounted) return;

      setState(() => _mostrarActivos = activo);

      _showNotice(
        nombre,
        original == null
            ? 'se registró correctamente'
            : 'se modificó correctamente',
      );
    } catch (e) {
      _showError('No se pudo guardar el negocio: $e');
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openBusiness(_Business negocio) {
    if (!negocio.activo) return;

    SesionUsuario.seleccionarNegocio(negocio.id);
    nombreNegocioActual = negocio.name;

    Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/inicio'),
        builder: (_) => Screen5(businessName: negocio.name),
      ),
    );
  }

 
Future<void> _showCardMenu(
  _Business negocio,
  Offset globalPosition,
) async {
  HapticFeedback.mediumImpact();

  final overlay =
      Overlay.of(context).context.findRenderObject() as RenderBox;

  final action = await showMenu<String>(
    context: context,
    color: Colors.white,
    elevation: 6,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    ),
    position: RelativeRect.fromRect(
      Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 0, 0),
      Offset.zero & overlay.size,
    ),
    items: [
      const PopupMenuItem(
        value: 'modificar',
        child: Row(
          children: [
            Icon(Icons.edit_outlined, color: AppColors.primary),
            SizedBox(width: 12),
            Text('Modificar', style: TextStyle(fontSize: 18)),
          ],
        ),
      ),
      PopupMenuItem(
        value: negocio.activo ? 'desactivar' : 'activar',
        child: Row(
          children: [
            Icon(
              negocio.activo
                  ? Icons.pause_circle_outline
                  : Icons.play_circle_outline,
              color: AppColors.primary,
            ),
            const SizedBox(width: 12),
            Text(
              negocio.activo ? 'Desactivar' : 'Activar',
              style: const TextStyle(fontSize: 18),
            ),
          ],
        ),
      ),
    ],
  );

  if (!mounted || action == null) return;

  if (action == 'modificar') {
    await _openBusinessForm(original: negocio);
  } else if (action == 'desactivar') {
    await _confirmDeactivate(negocio);
  } else if (action == 'activar') {
    await _openBusinessForm(original: negocio);
  }
}


  
Future<void> _confirmDeactivate(_Business negocio) async {
  if (negocio.esPrincipal) {
    _showError('El negocio principal no se puede desactivar.');
    return;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => _DeactivateDialog(name: negocio.name),
  );

  if (confirmed != true || !mounted) return;

  try {
    // Comprobar si estamos desactivando el negocio seleccionado.
    final eraSeleccionado = SesionUsuario.negocioId == negocio.id;

    await _businessRepository.desactivarNegocio(
      negocioId: negocio.id,
      usuarioId: widget.usuarioId,
    );

    await _cargarNegocios();

    if (!mounted) return;

    // Si era el negocio seleccionado, cambiar al siguiente activo.
    if (eraSeleccionado) {
      if (_negociosActivos.isNotEmpty) {
        final siguiente = _negociosActivos.first;

        SesionUsuario.seleccionarNegocio(siguiente.id);
        nombreNegocioActual = siguiente.name;
      } else {
        SesionUsuario.negocioId = null;
        nombreNegocioActual = '';
      }
    }

    setState(() => _mostrarActivos = false);

    _showNotice(
      negocio.name,
      'se desactivó correctamente',
    );
  } catch (e) {
    _showError('No se pudo desactivar el negocio: $e');
  }
}

  @override
  Widget build(BuildContext context) {
    final negocios = _filtered;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 18),
              const Column(
                children: [
                  Text(
                    'Lista de Negocios',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Administrador',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SearchField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: PopupMenuButton<bool>(
                  initialValue: _mostrarActivos,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onSelected: (value) {
                    setState(() => _mostrarActivos = value);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: true,
                      child: Text(
                        'Lista de negocios: activos',
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
                    PopupMenuItem(
                      value: false,
                      child: Text(
                        'Lista de negocios: inactivos',
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
                  ],
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _mostrarActivos
                            ? 'Lista de negocios: activos'
                            : 'Lista de negocios: inactivos',
                        style: const TextStyle(
                          fontSize: 18,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: _cargando
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            )
                          : negocios.isEmpty
                          ? Align(
                              alignment: Alignment.topCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 24),
                                child: Text(
                                  _listaActual.isEmpty
                                      ? (_mostrarActivos
                                            ? 'No hay ningún negocio registrado'
                                            : 'No hay ningún negocio inactivo')
                                      : 'No se encontraron negocios',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: AppColors.text,
                                  ),
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.only(top: 8, bottom: 8),
                              itemCount: negocios.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 16),
                              itemBuilder: (_, index) {
                                final negocio = negocios[index];

                                return _BusinessCard(
                                  business: negocio,
                                  onTap: () => _openBusiness(negocio),
                                  onLongPress: (position) =>
                                      _showCardMenu(negocio, position),
                                );
                              },
                            ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.25),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: _notice == null
                            ? const SizedBox.shrink(key: ValueKey('sin-aviso'))
                            : _NoticeBanner(
                                key: ValueKey(
                                  '${_notice!.name}-${_notice!.message}',
                                ),
                                notice: _notice!,
                                onTap: _hideNotice,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 66,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(33),
                    ),
                  ),
                  onPressed: _cargando ? null : () => _openBusinessForm(),
                  child: const Text(
                    'Registrar nuevo negocio',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// BUSCADOR
// ============================================================

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  const _SearchField({required this.controller, this.onChanged});

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(33)),
      borderSide: BorderSide(color: AppColors.primary, width: 3),
    );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      textAlign: TextAlign.center,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 18),
      decoration: const InputDecoration(
        hintText: 'Buscar negocio',
        hintStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        prefixIcon: SizedBox(width: 48),
        suffixIcon: Padding(
          padding: EdgeInsets.only(right: 12),
          child: Icon(Icons.search, color: AppColors.primary, size: 36),
        ),
        enabledBorder: border,
        focusedBorder: border,
        border: border,
      ),
    );
  }
}

// ============================================================
// AVISO DE OPERACIÓN
// ============================================================

class _Notice {
  final String name;
  final String message;

  const _Notice({required this.name, required this.message});
}

class _NoticeBanner extends StatelessWidget {
  final _Notice notice;
  final VoidCallback onTap;

  const _NoticeBanner({super.key, required this.notice, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.green,
          borderRadius: BorderRadius.circular(33),
        ),
        child: Text.rich(
          TextSpan(
            style: const TextStyle(fontSize: 18, color: Colors.white),
            children: [
              const TextSpan(
                text: 'El negocio ',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              TextSpan(text: notice.name),
              TextSpan(
                text: '\n${notice.message}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

// ============================================================
// DIÁLOGO PARA DESACTIVAR
// ============================================================

class _DeactivateDialog extends StatelessWidget {
  final String name;

  const _DeactivateDialog({required this.name});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.primary,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(33)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Desactivar negocio',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            Container(height: 1.5, color: Colors.white),
            const SizedBox(height: 20),
            Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: 18, color: Colors.white),
                children: [
                  const TextSpan(text: '¿Quieres desactivar el negocio '),
                  TextSpan(
                    text: name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(text: '?'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'El negocio dejará de aparecer entre los activos. '
              'Sus datos se conservarán.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.white70),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white, width: 3),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(33),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text(
                        'Cancelar',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(33),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text(
                        'Desactivar',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// BOTÓN DE ESTADO
// ============================================================

class _StatusButton extends StatelessWidget {
  final bool active;
  final VoidCallback onPressed;

  const _StatusButton({required this.active, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(33),
    );

    return SizedBox(
      height: 56,
      child: active
          ? ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                elevation: 0,
                shape: shape,
              ),
              onPressed: onPressed,
              child: const Text(
                'Negocio activo',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            )
          : OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white, width: 3),
                foregroundColor: Colors.white,
                shape: shape,
              ),
              onPressed: onPressed,
              child: const Text(
                'Negocio inactivo',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
    );
  }
}

// ============================================================
// PRIMER FORMULARIO: DATOS PRINCIPALES
// ============================================================

class _RegisterBusinessSheet extends StatefulWidget {
  final _Business? initial;

  const _RegisterBusinessSheet({this.initial});

  @override
  State<_RegisterBusinessSheet> createState() => _RegisterBusinessSheetState();
}

class _RegisterBusinessSheetState extends State<_RegisterBusinessSheet> {
  static const List<String> _giros = ['Abarrotes', 'Ropa', 'Papelería', 'Otro'];

  late final TextEditingController _nameController = TextEditingController(
    text: widget.initial?.name,
  );

  late final TextEditingController _phoneController = TextEditingController(
    text: widget.initial?.phoneDigits,
  );

  late String? _giro = widget.initial?.type.isEmpty == true
      ? null
      : widget.initial?.type;

  late bool _activo = widget.initial?.activo ?? true;

  String? _validationMessage;

  bool get _isEditing => widget.initial != null;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _next() {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    final error = validarNombreNegocio(name) ?? validarTelefonoNegocio(phone);

    if (error != null) {
      setState(() => _validationMessage = error);
      return;
    }

    Navigator.pop(context, {
      'nombre': name,
      'giro': _giro ?? '',
      'telefono': phone.isEmpty ? '' : '+52 $phone',
      'activo': _activo ? '1' : '0',
    });
  }

  InputDecoration _decoration() {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(33)),
      borderSide: BorderSide(color: Colors.white, width: 3),
    );

    return const InputDecoration(
      contentPadding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      enabledBorder: border,
      focusedBorder: border,
      border: border,
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);

    return SheetDragScope(
      child: Container(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.88),
        decoration: const BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.vertical(top: Radius.circular(33)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SheetHandle(),
                  Text(
                    _isEditing
                        ? 'Modificar negocio'
                        : 'Registrar nuevo negocio',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(height: 1.5, color: Colors.white),
                  const SizedBox(height: 24),
                  const Text(
                    'El nombre comercial es obligatorio',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, color: Colors.white),
                  ),
                  const SizedBox(height: 24),
                  _label('Nombre comercial'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    cursorColor: Colors.white,
                    style: const TextStyle(fontSize: 18, color: Colors.white),
                    inputFormatters: [LengthLimitingTextInputFormatter(80)],
                    onChanged: (_) {
                      if (_validationMessage != null) {
                        setState(() => _validationMessage = null);
                      }
                    },
                    decoration: _decoration(),
                  ),
                  const SizedBox(height: 20),
                  _label('Giro de negocio (opcional)'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _giro,
                    isExpanded: true,
                    dropdownColor: AppColors.primary,
                    borderRadius: BorderRadius.circular(24),
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      color: Colors.white,
                      size: 32,
                    ),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    hint: const Text(
                      'Seleccionar giro',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white70,
                      ),
                    ),
                    items: [
                      for (final giro in _giros)
                        DropdownMenuItem(value: giro, child: Text(giro)),
                    ],
                    onChanged: (value) {
                      setState(() => _giro = value);
                    },
                    decoration: _decoration(),
                  ),
                  const SizedBox(height: 20),
                  _label('Teléfono del negocio (opcional)'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    cursorColor: Colors.white,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    onChanged: (_) {
                      if (_validationMessage != null) {
                        setState(() => _validationMessage = null);
                      }
                    },
                    decoration: _decoration().copyWith(
                      prefixText: '+52 ',
                      prefixStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    onSubmitted: (_) => _next(),
                  ),
                  if (_validationMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _validationMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Container(height: 1.5, color: Colors.white),
                  const SizedBox(height: 20),
                  _StatusButton(
                    active: _activo,
                    onPressed: () {
                      setState(() => _activo = !_activo);
                    },
                  ),
                  const SizedBox(height: 16),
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
                      onPressed: _next,
                      child: const Text(
                        'Siguiente',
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
        ),
      ),
    );
  }
}

// ============================================================
// SEGUNDO FORMULARIO: DATOS OPCIONALES
// ============================================================

class _OptionalBusinessSheet extends StatefulWidget {
  final _Business? initial;
  final bool initialActivo;

  const _OptionalBusinessSheet({this.initial, this.initialActivo = true});

  @override
  State<_OptionalBusinessSheet> createState() => _OptionalBusinessSheetState();
}

class _OptionalBusinessSheetState extends State<_OptionalBusinessSheet> {
  late final TextEditingController _emailController = TextEditingController(
    text: widget.initial?.email,
  );

  late final TextEditingController _addressController = TextEditingController(
    text: widget.initial?.address,
  );

  late final TextEditingController _rfcController = TextEditingController(
    text: widget.initial?.rfc,
  );

  late bool _activo = widget.initialActivo;

  late String? _logoPath = widget.initial?.logoPath;
  late String? _logoName = _logoPath?.split(RegExp(r'[\\/]')).last;

  String? _logoError;
  bool _submitted = false;

  bool get _isEditing => widget.initial != null;

  String? get _emailError => validarCorreoNegocio(_emailController.text);

  String? get _rfcError => validarRfcNegocio(_rfcController.text);

  String? get _addressError => validarDireccionNegocio(_addressController.text);

  @override
  void dispose() {
    _emailController.dispose();
    _addressController.dispose();
    _rfcController.dispose();
    super.dispose();
  }

  bool get _hasData =>
      _emailController.text.trim().isNotEmpty ||
      _addressController.text.trim().isNotEmpty ||
      _rfcController.text.trim().isNotEmpty ||
      _logoName != null;

  Future<void> _uploadLogo() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image == null || !mounted) return;

      final extension = image.path.split('.').last.toLowerCase();

      const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

      if (!allowedExtensions.contains(extension)) {
        setState(() {
          _logoError = 'Formato no permitido. Usa JPG, JPEG, PNG o WEBP.';
        });
        return;
      }

      setState(() {
        _logoPath = image.path;
        _logoName = image.name;
        _logoError = null;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _logoError = 'No se pudo abrir la galería.';
      });
    }
  }

  void _removeLogo() {
    setState(() {
      _logoName = null;
      _logoPath = null;
      _logoError = null;
    });
  }

  void _finish() {
    setState(() => _submitted = true);

    if (_emailError != null || _rfcError != null || _addressError != null) {
      return;
    }

    final data = <String, String>{
      'activo': _activo ? '1' : '0',
      if (_emailController.text.trim().isNotEmpty)
        'correo': _emailController.text.trim(),
      if (_addressController.text.trim().isNotEmpty)
        'direccion': _addressController.text.trim(),
      if (_rfcController.text.trim().isNotEmpty)
        'rfc': _rfcController.text.trim().toUpperCase(),
      'logo': ?_logoPath,
      if (_logoPath == null && widget.initial?.logoPath != null) 'logo': '',
    };

    Navigator.pop(context, data);
  }

  Widget _error(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 16),
      child: Text(
        text,
        style: const TextStyle(fontSize: 15, color: Colors.white),
      ),
    );
  }

  InputDecoration _decoration() {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(33)),
      borderSide: BorderSide(color: Colors.white, width: 3),
    );

    return const InputDecoration(
      contentPadding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      enabledBorder: border,
      focusedBorder: border,
      border: border,
    );
  }

  Widget _label(String text, {String? suffix}) {
    return Text.rich(
      TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        children: [
          if (suffix != null)
            TextSpan(
              text: ' $suffix',
              style: const TextStyle(fontWeight: FontWeight.normal),
            ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      cursorColor: Colors.white,
      style: const TextStyle(fontSize: 18, color: Colors.white),
      inputFormatters: [
        if (identical(controller, _addressController))
          LengthLimitingTextInputFormatter(150),
        if (identical(controller, _rfcController))
          FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9ñÑ&]')),
        if (identical(controller, _rfcController))
          LengthLimitingTextInputFormatter(13),
      ],
      decoration: _decoration(),
      onChanged: (_) => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);

    return SheetDragScope(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.92),
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.vertical(top: Radius.circular(33)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SheetHandle(),
                    Text(
                      _isEditing
                          ? 'Modificar negocio'
                          : 'Registrar nuevo negocio',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(height: 1.5, color: Colors.white),
                    const SizedBox(height: 20),
                    const Text(
                      'Estos campos son opcionales',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18, color: Colors.white),
                    ),
                    const SizedBox(height: 20),
                    _label('Correo electrónico', suffix: '(del negocio)'),
                    const SizedBox(height: 8),
                    _field(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                    ),
                    if (_submitted && _emailError != null) _error(_emailError!),
                    const SizedBox(height: 20),
                    _label('Dirección del negocio'),
                    const SizedBox(height: 8),
                    _field(
                      controller: _addressController,
                      keyboardType: TextInputType.streetAddress,
                      textInputAction: TextInputAction.next,
                    ),
                    if (_submitted && _addressError != null)
                      _error(_addressError!),
                    const SizedBox(height: 20),
                    _label('RFC'),
                    const SizedBox(height: 8),
                    _field(
                      controller: _rfcController,
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.done,
                      textCapitalization: TextCapitalization.characters,
                    ),
                    if (_submitted && _rfcError != null) _error(_rfcError!),
                    const SizedBox(height: 20),
                    _label('Logotipo del negocio'),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 64,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white, width: 3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(33),
                          ),
                        ),
                        onPressed: _uploadLogo,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.file_download_outlined,
                              color: Colors.white,
                              size: 28,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Subir archivo',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_logoError != null) _error(_logoError!),
                    if (_logoName != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.only(left: 20, right: 4),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 2),
                          borderRadius: BorderRadius.circular(33),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.image_outlined,
                              color: Colors.white,
                              size: 26,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _logoName!,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                              ),
                              onPressed: _removeLogo,
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Container(height: 1.5, color: Colors.white),
                    const SizedBox(height: 20),
                    _StatusButton(
                      active: _activo,
                      onPressed: () {
                        setState(() => _activo = !_activo);
                      },
                    ),
                    const SizedBox(height: 16),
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
                        onPressed: _finish,
                        child: Text(
                          (_hasData || _isEditing)
                              ? 'Guardar'
                              : 'Completar después',
                          style: const TextStyle(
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
          ),
        ),
      ),
    );
  }
}

// MODELO LOCAL DE NEGOCIO

class _Business {
  final int id;
  final String name;
  final String type;
  final String phone;
  final bool activo;
  final bool esPrincipal;
  final String? email;
  final String? address;
  final String? rfc;
  final String? logoPath;

  const _Business({
    required this.id,
    required this.name,
    required this.type,
    required this.phone,
    this.activo = true,
    this.esPrincipal = false,
    this.email,
    this.address,
    this.rfc,
    this.logoPath,
  });

  String get phoneDigits => phone.replaceFirst('+52 ', '');

  factory _Business.fromDatabase(Map<String, Object?> map) {
    return _Business(
      id: (map['negocio_id'] as num).toInt(),
      name: map['negocio_nombre_comercial']?.toString() ?? '',
      type: map['negocio_giro']?.toString() ?? '',
      phone: map['negocio_telefono']?.toString() ?? '',
      activo: map['negocio_activo'] == 1,
      esPrincipal: map['negocio_es_principal'] == 1,
      email: map['negocio_correo']?.toString(),
      address: map['negocio_direccion']?.toString(),
      rfc: map['negocio_rfc']?.toString(),
      logoPath: map['negocio_logo']?.toString(),
    );
  }

  Map<String, String> toFormMap() {
    return {
      'nombre': name,
      'giro': type,
      'telefono': phone,
      'activo': activo ? '1' : '0',
      'correo': ?email,
      'direccion': ?address,
      'rfc': ?rfc,
      'logo': ?logoPath,
    };
  }
}

// ============================================================
// TARJETA DE NEGOCIO
// ============================================================

class _BusinessCard extends StatelessWidget {
  final _Business business;
  final VoidCallback onTap;
  final ValueChanged<Offset> onLongPress;

  const _BusinessCard({
    required this.business,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final path = business.logoPath;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPressStart: (details) {
        onLongPress(details.globalPosition);
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(33),
        ),
        child: Row(
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: path == null || path.isEmpty
                  ? const Icon(
                      Icons.storefront_outlined,
                      color: AppColors.primary,
                      size: 54,
                    )
                  : Image.file(
                      File(path),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.storefront_outlined,
                        color: AppColors.primary,
                        size: 54,
                      ),
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    business.name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    business.type.isEmpty
                        ? 'Giro no especificado'
                        : business.type,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 18, color: Colors.white),
                  ),
                  if (business.esPrincipal) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Negocio principal',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white70,
                      ),
                    ),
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
