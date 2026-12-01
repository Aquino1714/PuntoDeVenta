import 'package:material_ui/material_ui.dart';
import 'colors/colors.dart';
import 'database/database_helper.dart';
import 'database/sesion_usuario.dart';
import 'screens/inventario/inventario.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Usa el primer negocio que exista en la BD del celular
  final db = await abrirBaseDeDatos();
  final negocios = await db.query('negocios', limit: 1);
  if (negocios.isNotEmpty) {
    SesionUsuario.seleccionarNegocio(negocios.first['negocio_id'] as int);
  }

  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorSchemeSeed: AppColors.primary,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: Colors.white,
    ),
    home: const InventarioScreen(),
  ));
}