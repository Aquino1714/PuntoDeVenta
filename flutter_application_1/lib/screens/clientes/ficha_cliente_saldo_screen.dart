import 'package:material_ui/material_ui.dart';

import '../../models/cliente.dart' as modelo;
import '../../repositories/cliente_repository.dart';
import '../../formularios/registrar_abono_screen.dart';
import '../../formularios/nuevo_cliente_screen.dart';
import '../../widgets/widgets.dart';

class FichaClienteSaldoScreen extends StatefulWidget {
  final modelo.Cliente cliente;

  const FichaClienteSaldoScreen({super.key, required this.cliente});

  @override
  State<FichaClienteSaldoScreen> createState() =>
      _FichaClienteSaldoScreenState();
}

class _FichaClienteSaldoScreenState extends State<FichaClienteSaldoScreen> {
  final _repository = ClienteRepository();

  late Future<List<Map<String, dynamic>>> _creditos;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  void _cargar() {
    _creditos = _repository.obtenerCreditos(widget.cliente.clienteId!);
  }

  Future<void> _registrarAbono(int creditoId) async {
    final resultado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            RegistrarAbonoScreen(cliente: widget.cliente, creditoId: creditoId),
      ),
    );

    if (resultado == true && mounted) {
      setState(_cargar);
    }
  }

  Future<void> _editar() async {
    final resultado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NuevoClienteScreen(editar: widget.cliente),
      ),
    );

    if (resultado == true && mounted) {
      setState(_cargar);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cliente = widget.cliente;

    return AppScaffold(
      child: ScreenBody(
        children: [
          const AppHeader(title: 'Créditos del cliente', back: true),
          ProfileHeader(cliente.nombreCompleto, 'ID ${cliente.clienteId}'),
          InfoBox(
            children: [
              InfoRow('Teléfono', cliente.clienteTelefono ?? '—'),
              InfoRow('Correo', cliente.clienteCorreo ?? '—'),
            ],
          ),
          OutlinedButton.icon(
            onPressed: _editar,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar cliente'),
          ),
          const SectionTitle('Saldo pendiente total'),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _creditos,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Text('Error al cargar créditos: ${snapshot.error}');
              }

              final creditos = snapshot.data!;
              final pendientes = creditos.where((credito) {
                return (credito['saldo_pendiente'] as num).toDouble() > 0.01;
              }).toList();

              final saldo = pendientes.fold<double>(
                0,
                (total, credito) =>
                    total + (credito['saldo_pendiente'] as num).toDouble(),
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DarkAmount(label: 'Total por cobrar', amount: money(saldo)),
                  const SectionTitle('Créditos registrados'),
                  if (creditos.isEmpty)
                    const Text('Este cliente no tiene créditos registrados.')
                  else
                    for (final credito in creditos)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Crédito #${credito['cred_id']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              InfoRow(
                                'Fecha',
                                '${credito['cred_fecha_inicio']}',
                              ),
                              InfoRow(
                                'Vencimiento',
                                '${credito['cred_fecha_vencimiento']}',
                              ),
                              InfoRow('Plazo', '${credito['cred_plazo']}'),
                              InfoRow(
                                'Monto original',
                                money(
                                  (credito['cred_monto_total'] as num)
                                      .toDouble(),
                                ),
                              ),
                              InfoRow(
                                'Abonado',
                                money(
                                  (credito['total_abonado'] as num).toDouble(),
                                ),
                              ),
                              InfoRow(
                                'Pendiente',
                                money(
                                  (credito['saldo_pendiente'] as num)
                                      .toDouble(),
                                ),
                                bold: true,
                              ),
                              const SizedBox(height: 10),
                              if ((credito['saldo_pendiente'] as num)
                                      .toDouble() >
                                  0.01)
                                FilledButton.icon(
                                  onPressed: () => _registrarAbono(
                                    credito['cred_id'] as int,
                                  ),
                                  icon: const Icon(Icons.payments_outlined),
                                  label: const Text('Registrar abono'),
                                )
                              else
                                const Text(
                                  'Crédito liquidado',
                                  textAlign: TextAlign.center,
                                ),
                            ],
                          ),
                        ),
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

String money(num value) => '\$${value.toStringAsFixed(2)}';
