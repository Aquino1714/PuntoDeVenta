import 'package:material_ui/material_ui.dart'; // el MISMO que usa main.dart
import 'colors/colors.dart';
import 'screens/inventario/inventario.dart';


void main() {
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