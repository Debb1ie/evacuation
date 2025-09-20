import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:marikina_flood_forecast/features/auth/application/auth_service.dart';
import 'package:marikina_flood_forecast/features/auth/presentation/pages/welcome_page.dart';
import 'package:marikina_flood_forecast/features/home/presentation/pages/home_page.dart';
import 'package:marikina_flood_forecast/features/auth/presentation/pages/login_page.dart';
import 'package:marikina_flood_forecast/features/auth/presentation/pages/splash_page.dart';
import 'package:marikina_flood_forecast/features/auth/presentation/pages/signup_page.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/measurement_units_page.dart';
import 'package:marikina_flood_forecast/features/dashboard/presentation/pages/flood_forecast_page.dart';
import 'package:marikina_flood_forecast/features/notification/presentation/pages/notification_settings_page.dart';

final authService = AuthService();

final router = GoRouter(
  initialLocation: '/splash', // ALWAYS start at the splash page.
  refreshListenable: authService,
  redirect: (BuildContext context, GoRouterState state) {
    // 1. Wait for the AuthService to be ready.
    // If it's not initialized, stay on the splash screen.
    if (!authService.isInitialized) {
      return state.matchedLocation == '/splash' ? null : '/splash';
    }

    // 2. Once initialized, run the original logic.
    final bool loggedIn = authService.isLoggedIn;
    final onAuthScreen = state.matchedLocation == '/' || state.matchedLocation == '/login' || state.matchedLocation == '/signup'; 
    final onSplashScreen = state.matchedLocation == '/splash'; 

    if (onSplashScreen) {
      // If initialized and on the splash screen, decide where to go.
      return loggedIn ? '/home' : '/';
    }
    
    if (!loggedIn && !onAuthScreen) {
      // If not logged in and trying to access a protected page, go to welcome.
      return '/';
    }

    if (loggedIn && onAuthScreen) {
      // If logged in and on an auth screen, go to home.
      return '/home';
    }
    
    // No redirect needed.
    return null;
  },
  routes: [
    // Add the route for our new SplashPage
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashPage(),
    ),
    GoRoute(
      path: '/',
      builder: (context, state) => const WelcomePage(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: '/signup',
      builder: (context, state) => const SignUpPage(),
    ),
    GoRoute(
      path: '/flood-forecast',
      builder: (context, state) => const RiverForecastPage(),
    ),
    GoRoute(
      path: '/notification-settings',
      builder: (context, state) => const NotificationSettingsPage(),
    )
  ],
);