import 'package:material_ui/material_ui.dart';

import '../../models/cliente.dart' as modelo;
import '../../repositories/cliente_repository.dart';
import '../../database/database_helper.dart';
import '../../formularios/nuevo_cliente_screen.dart';
import '../../widgets/widgets.dart';

class FichaClienteScreen extends StatefulWidget {
  final modelo.Cliente cliente;

  const FichaClienteScreen({super.key, required this.cliente});

  @override
  State<FichaClienteScreen> createState() => _FichaClienteScreenState();
}

class _FichaClienteScreenState extends State<FichaClienteScreen> {
  final _repository = ClienteRepository();

  late Future<_FichaData> _datos;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  void _cargar() {
    _datos = _obtenerDatos();
  }

  Future<_FichaData> _obtenerDatos() async {
    final cliente = widget.cliente;
    final creditos = await _repository.obtenerCreditos(cliente.clienteId!);
    final saldo = await _repository.obtenerSaldoCliente(cliente.clienteId!);

    final db = await abrirBaseDeDatos();
    final compras = await db.rawQuery(
      '''
      SELECT venta_id, venta_fecha, venta_total, venta_metodo_pago
      FROM ventas
      WHERE venta_cliente_id = ?
        AND venta_negocio_id = ?
      ORDER BY venta_id DESC
      LIMIT 10
      ''',
      [cliente.clienteId, cliente.clienteNegocioId],
    );

    return _FichaData(creditos: creditos, compras: compras, saldo: saldo);
  }

  Future<void> _editar() async {
    final actualizado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NuevoClienteScreen(editar: widget.cliente),
      ),
    );

    if (actualizado == true && mounted) {
      setState(_cargar);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.cliente;

    return AppScaffold(
      child: ScreenBody(
        children: [
          const AppHeader(title: 'Ficha de cliente', back: true),
          ProfileHeader(c.nombreCompleto, 'ID ${c.clienteId} · Cliente'),
          InfoBox(
            children: [
              InfoRow('Teléfono', c.clienteTelefono ?? '—'),
              InfoRow('Correo', c.clienteCorreo ?? '—'),
              InfoRow('Dirección', c.clienteDireccion ?? '—'),
              InfoRow(
                'Pago habitual',
                c.clienteTipoPagoHabitual ?? 'No especificado',
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _editar,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar cliente'),
          ),
          const SectionTitle('Resumen de cuenta'),
          FutureBuilder<_FichaData>(
            future: _datos,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Text('Error al cargar el cliente: ${snapshot.error}');
              }

              final datos = snapshot.data!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DarkAmount(
                    label: 'Saldo pendiente',
                    amount: money(datos.saldo),
                  ),
                  const SizedBox(height: 12),
                  InfoBox(
                    children: [
                      InfoRow(
                        'Créditos registrados',
                        '${datos.creditos.length}',
                      ),
                      InfoRow('Compras registradas', '${datos.compras.length}'),
                    ],
                  ),
                  const SectionTitle('Créditos'),
                  if (datos.creditos.isEmpty)
                    const Text(
                      'Este cliente todavía no tiene créditos registrados.',
                    )
                  else
                    InfoBox(
                      children: [
                        for (final credito in datos.creditos)
                          InfoRow(
                            'Crédito #${credito['cred_id']} · ${credito['cred_plazo']}',
                            money(
                              (credito['saldo_pendiente'] as num).toDouble(),
                            ),
                          ),
                      ],
                    ),
                  const SectionTitle('Últimas compras'),
                  if (datos.compras.isEmpty)
                    const Text('Sin compras registradas.')
                  else
                    InfoBox(
                      children: [
                        for (final compra in datos.compras)
                          InfoRow(
                            'Venta #${compra['venta_id']} · ${compra['venta_fecha']}',
                            money((compra['venta_total'] as num).toDouble()),
                          ),
                      ],
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FichaData {
  final List<Map<String, dynamic>> creditos;
  final List<Map<String, dynamic>> compras;
  final double saldo;

  const _FichaData({
    required this.creditos,
    required this.compras,
    required this.saldo,
  });
}

String money(num value) => '\$${value.toStringAsFixed(2)}';
