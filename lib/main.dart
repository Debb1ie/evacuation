import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:marikina_flood_forecast/core/constants.dart';
import 'package:marikina_flood_forecast/core/router.dart';
import 'package:marikina_flood_forecast/core/theme.dart';
import 'package:marikina_flood_forecast/features/auth/application/auth_service.dart';
import 'package:marikina_flood_forecast/features/home/data/datasources/weather_remote_data_source.dart';
import 'package:marikina_flood_forecast/features/home/data/repositories/weather_repository_impl.dart';
import 'package:marikina_flood_forecast/features/home/application/station_provider.dart';
import 'package:marikina_flood_forecast/features/profile/application/settings_view_model.dart';
import 'package:marikina_flood_forecast/features/notification/application/notification_service.dart';
import 'package:marikina_flood_forecast/features/notification/application/notification_manager.dart';
import 'package:marikina_flood_forecast/features/notification/application/notification_scheduler_service.dart';
import 'package:marikina_flood_forecast/features/evacuation/presentation/pages/evacuation_page.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'services/water_api_client.dart';
import 'features/dashboard/application/water_level_provider.dart';
import 'features/dashboard/application/forecast_provider.dart';

/// Request location permissions on app startup
Future<void> _requestLocationPermission() async {
  try {
    // Check if location services are enabled
    bool serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      debugPrint('Location services are disabled');
      return;
    }

    // Check current permission status
    geo.LocationPermission permission = await geo.Geolocator.checkPermission();

    if (permission == geo.LocationPermission.denied) {
      // Request permission
      permission = await geo.Geolocator.requestPermission();
      debugPrint('Location permission requested: $permission');
    } else if (permission == geo.LocationPermission.deniedForever) {
      debugPrint('Location permissions are permanently denied');
    } else {
      debugPrint('Location permission already granted: $permission');
    }
  } catch (e) {
    debugPrint('Error requesting location permission: $e');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('Could not load .env file: $e');
  }
  
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  // Request location permissions on startup
  await _requestLocationPermission();

  // Initialize notification services


  final httpClient = http.Client();
  final weatherRepository = WeatherRepositoryImpl(
    remoteDataSource: WeatherRemoteDataSourceImpl(client: httpClient),
  );
  final waterApiClient = WaterApiClient();

  // Initialize notification services
  final notificationService = NotificationService();
  final notificationManager = NotificationManager();
  final notificationScheduler = NotificationSchedulerService(
    notificationService: notificationService,
    notificationManager: notificationManager,
  );
  await notificationScheduler.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authService),
        // Add the new StationProvider
        ChangeNotifierProvider(
          create: (_) => StationProvider(weatherRepository),
        ),
        ChangeNotifierProxyProvider<StationProvider, ForecastProvider>(
          create: (_) => ForecastProvider(client: httpClient),
          update: (_, station, forecast) => forecast!
            ..syncWithStation(
              station.selectedStation,
              station.weatherVersion,
            ),
        ),
        ChangeNotifierProvider(create: (_) => SettingsViewModel()),
        ChangeNotifierProxyProvider<StationProvider, WaterLevelProvider>(
          create: (_) => WaterLevelProvider(waterApiClient),
          update: (_, station, water) =>
              water!..updateStation(station.selectedStation.name),
        ),
        // Notification services
        ChangeNotifierProvider.value(value: notificationService),
        ChangeNotifierProvider.value(value: notificationScheduler),
        // Evacuation state provider
        ChangeNotifierProvider(create: (_) => EvacuationStateProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<SettingsViewModel>().themeMode;
    return MaterialApp.router(
      title: 'Flood Forecasting App',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}