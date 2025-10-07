import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:marikina_flood_forecast/features/auth/application/auth_service.dart';
import 'package:marikina_flood_forecast/features/auth/presentation/pages/welcome_page.dart';
import 'package:marikina_flood_forecast/features/home/presentation/pages/home_page.dart';
import 'package:marikina_flood_forecast/features/auth/presentation/pages/login_page.dart';
import 'package:marikina_flood_forecast/features/auth/presentation/pages/splash_page.dart';
import 'package:marikina_flood_forecast/features/auth/presentation/pages/signup_page.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/measurement_units_page.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/weather_info_page.dart';
import 'package:marikina_flood_forecast/features/dashboard/presentation/pages/flood_forecast_page.dart';
import 'package:marikina_flood_forecast/features/notification/presentation/pages/notification_settings_page.dart';
import 'package:marikina_flood_forecast/features/evacuation/presentation/pages/evacuation_page.dart';

// Initialize AuthService for listening to authentication state changes
final authService = AuthService();

// Configure GoRouter for navigation
final router = GoRouter(
  initialLocation: '/splash', // Start with splash screen for proper auth flow
  refreshListenable: authService, // Listen for auth state changes
  // Redirect logic based on authentication and initialization state
  redirect: (BuildContext context, GoRouterState state) {
    // Wait for AuthService initialization
    if (!authService.isInitialized) {
      return state.matchedLocation == '/splash' ? null : '/splash';
    }

    // Check authentication status
    final bool loggedIn = authService.isLoggedIn;
    // Define auth-related routes
    final bool onAuthScreen = state.matchedLocation == '/' ||
        state.matchedLocation == '/login' ||
        state.matchedLocation == '/signup' ||
        state.matchedLocation == '/splash';
    final bool onSplashScreen = state.matchedLocation == '/splash';

    // Redirect from splash screen after initialization
    if (onSplashScreen) {
      return loggedIn ? '/home' : '/';
    }

    // Redirect unauthenticated users from protected routes to welcome page
    if (!loggedIn && !onAuthScreen) {
      return '/';
    }

    // Redirect authenticated users from auth screens to home
    if (loggedIn && onAuthScreen) {
      return '/home';
    }

    // No redirect needed
    return null;
  },
  // Define all available routes
  routes: [
    GoRoute(
      path: '/splash',
      name: 'splash',
      builder: (context, state) => const SplashPage(),
    ),
    GoRoute(
      path: '/',
      name: 'welcome',
      builder: (context, state) => const WelcomePage(),
    ),
    GoRoute(
      path: '/login',
      name: 'login',
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: '/home',
      name: 'home',
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: '/signup',
      name: 'signup',
      builder: (context, state) => const SignUpPage(),
    ),
    GoRoute(
      path: '/flood-forecast',
      builder: (context, state) => const RiverForecastPage(),
    ),
    GoRoute(
      path: '/notification-settings',
      builder: (context, state) => const NotificationSettingsPage(),
    ),
    GoRoute(
      path: '/evacuation',
      name: 'evacuation',
      builder: (context, state) => const EvacuationPage(),
    ),
    GoRoute(
      path: '/measurement-units',
      name: 'measurement-units',
      builder: (context, state) => const MeasurementUnitsPage(),
    ),
    GoRoute(
      path: '/weather-info',
      name: 'weather-info',
      builder: (context, state) => const WeatherInfoPage(),
    ),
  ],
  // Handle invalid routes
  errorBuilder: (context, state) => Scaffold(
    body: Center(
      child: Text('Page not found: ${state.matchedLocation}'),
    ),
  ),
);
