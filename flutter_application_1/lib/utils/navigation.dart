import 'package:material_ui/material_ui.dart';

import '../models/cliente.dart' as modelo;
import '../repositories/cliente_repository.dart';
import '../screens/clientes/ficha_cliente_screen.dart';
import '../screens/clientes/ficha_cliente_saldo_screen.dart';

Future<void> openCliente(BuildContext context, modelo.Cliente cliente) async {
  try {
    final saldo = await ClienteRepository().obtenerSaldoCliente(
      cliente.clienteId!,
    );

    if (!context.mounted) return;

    final pantalla = saldo > 0.01
        ? FichaClienteSaldoScreen(cliente: cliente)
        : FichaClienteScreen(cliente: cliente);

    Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
  } catch (e) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('No se pudo abrir el cliente: $e')));
  }
}
