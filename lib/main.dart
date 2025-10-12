import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:marikina_flood_forecast/core/constants.dart';
import 'package:marikina_flood_forecast/core/router.dart';
import 'package:marikina_flood_forecast/core/theme.dart';
import 'package:marikina_flood_forecast/features/home/data/datasources/weather_remote_data_source.dart';
import 'package:marikina_flood_forecast/features/home/data/repositories/weather_repository_impl.dart';
import 'package:marikina_flood_forecast/features/home/application/station_provider.dart';
import 'package:marikina_flood_forecast/features/profile/application/settings_view_model.dart';
import 'package:marikina_flood_forecast/features/notification/application/notification_service.dart';
import 'package:marikina_flood_forecast/features/notification/application/notification_manager.dart';
import 'package:marikina_flood_forecast/features/notification/application/notification_scheduler_service.dart';
import 'package:marikina_flood_forecast/features/notification/application/notification_permissions_service.dart';
import 'package:marikina_flood_forecast/features/evacuation/presentation/pages/evacuation_page.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'services/water_api_client.dart';
import 'features/dashboard/application/water_level_provider.dart';
import 'features/dashboard/application/forecast_provider.dart';
import 'features/dashboard/application/river_prediction_provider.dart';
import 'package:marikina_flood_forecast/features/notification/application/email_notification_service.dart';
import 'package:background_fetch/background_fetch.dart';

const backgroundFetchTaskId = 'hydrocast_bg_fetch_task';

Future<void> _configureBackgroundFetch() async {
  await BackgroundFetch.configure(
    BackgroundFetchConfig(
      minimumFetchInterval: 1,
      stopOnTerminate: false,
      enableHeadless: true,
      startOnBoot: true,
      forceAlarmManager: false,
      requiredNetworkType: NetworkType.ANY,
      requiresBatteryNotLow: false,
      requiresCharging: false,
      requiresStorageNotLow: false,
      requiresDeviceIdle: false,
    ),
    _onBackgroundFetch,
    _onBackgroundFetchTimeout,
  );

  await BackgroundFetch.start();
}

Future<void> _onBackgroundFetch(String taskId) async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);

  final notificationService = NotificationService();
  final notificationService = NotificationService();
  final notificationManager = NotificationManager();
  final emailNotificationService = EmailNotificationService();
  final notificationScheduler = NotificationSchedulerService(
    notificationService: notificationService,
    notificationManager: notificationManager,
    emailNotificationService: emailNotificationService,
    authService: authService,
  );

  await notificationScheduler.initialize();
  await notificationScheduler.runBackgroundTick();

  BackgroundFetch.finish(taskId);
}

void _onBackgroundFetchTimeout(String taskId) {
  BackgroundFetch.finish(taskId);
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

  final httpClient = http.Client();
  final weatherRepository = WeatherRepositoryImpl(
    remoteDataSource: WeatherRemoteDataSourceImpl(client: httpClient),
  );
  final waterApiClient = WaterApiClient();

  // Initialize notification services
  final notificationService = NotificationService();
  final notificationManager = NotificationManager(notificationService: notificationService);
  final emailNotificationService = EmailNotificationService();
  final notificationScheduler = NotificationSchedulerService(
    notificationService: notificationService,
    notificationManager: notificationManager,
    emailNotificationService: emailNotificationService,
    authService: authService,
  );
  await notificationScheduler.initialize();
  await notificationScheduler.start();

  await _configureBackgroundFetch();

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
        ChangeNotifierProvider(create: (_) => NotificationPermissionsService()),
        ChangeNotifierProvider.value(value: notificationScheduler),
        Provider.value(value: emailNotificationService),
        // River prediction provider
        ChangeNotifierProvider(
          create: (_) => RiverPredictionProvider(),
          lazy: false, // Initialize immediately
        ),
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