import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:marikina_flood_forecast/core/constants.dart';
import 'package:marikina_flood_forecast/core/router.dart';
import 'package:marikina_flood_forecast/core/theme.dart';
import 'package:marikina_flood_forecast/features/auth/application/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );
  
  runApp(
    ChangeNotifierProvider.value(
      value: authService, // Use the instance from router.dart
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Flood Forecasting App',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system, // Or ThemeMode.light, ThemeMode.dark
      routerConfig: router,
    );
  }
}