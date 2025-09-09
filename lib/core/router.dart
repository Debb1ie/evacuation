import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart'; 
import 'package:marikina_flood_forecast/features/auth/application/auth_service.dart'; 
import 'package:marikina_flood_forecast/features/auth/presentation/pages/welcome_page.dart';
import 'package:marikina_flood_forecast/features/home/presentation/pages/home_page.dart';

//  listen to auth changes to rebuild the router
final authService = AuthService();

final router = GoRouter(
  // This tells the router to re-evaluate the route when authService notifies listeners
  refreshListenable: authService,
  redirect: (BuildContext context, GoRouterState state) {
    //   check  service instead of Supabase
    final bool loggedIn = authService.isLoggedIn;
    final onWelcomeScreen = state.matchedLocation == '/';

    if (!loggedIn) {
      // If not logged in, they MUST be on the welcome screen.
      return onWelcomeScreen ? null : '/';
    }

    // If logged in and on the welcome screen, redirect to home.
    if (onWelcomeScreen) {
      return '/home';
    }

    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const WelcomePage(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomePage(),
    ),
  ],
);