
import 'package:material_ui/material_ui.dart';

import 'colors/colors.dart';
import 'data/data.dart';
import 'screens/acceso/home_screen.dart';
import 'database/database_helper.dart';
import 'navigation/route_observer.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await abrirBaseDeDatos();
  await store.load();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorObservers: [appRouteObserver],
      title: 'My Business',
      debugShowCheckedModeBanner: false,

      localizationsDelegates: GlobalMaterialLocalizations.delegates,

      supportedLocales: const [
        Locale('es'),
        Locale('en'),
      ],

      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: AppColors.primary,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: Colors.white,
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            shape: const StadiumBorder(),
            foregroundColor: AppColors.primary,
            side: const BorderSide(
              color: AppColors.primary,
              width: 1.4,
            ),
            minimumSize: const Size(0, 44),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: const StadiumBorder(),
          ),
        ),
      ),

      home: const HomeScreen(),
    );
  }
}
