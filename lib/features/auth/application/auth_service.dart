import 'dart:async';
import 'package:flutter/foundation.dart'; // For kIsWeb
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  StreamSubscription<AuthState>? _authStateSubscription;

  bool _isInitialized = false;
  // constructor starts listening to real auth state changes.
  AuthService() {
    _authStateSubscription = _supabase.auth.onAuthStateChange.listen((data) {
      print('AUTH SERVICE: Auth state changed! Event: ${data.event}, Session: ${data.session}');
      _isInitialized = true;
      notifyListeners();
    }, onError: (error) {
      print('AUTH SERVICE: Auth error! $error');
      _isInitialized = true;
      notifyListeners();
    });
  }

  bool get isInitialized => _isInitialized;
  // check the real session.
  bool get isLoggedIn => _supabase.auth.currentSession != null;
  // Get current user info
  User? get currentUser => _supabase.auth.currentUser;

// Sign up with Email and Password ---
  Future<String?> signUpWithEmail(String email, String password) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
      );
      if (response.user?.identities?.isEmpty == true) {
        return 'An account with this email already exists.';
      }
      // Supabase sends a confirmation email by default.
      // The user needs to click the link in the email to complete the sign-up.
      return null; // Success
    } on AuthException catch (e) {
      return e.message; // Return error message
    } catch (e) {
      return 'An unexpected error occurred.';
    }
  }

  // Sign in with Email and Password
  Future<String?> signInWithEmail(String email, String password) async {
    try {
      await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return null; // Success
    } on AuthException catch (e) {
      return e.message; // Return error message
    } catch (e) {
      return 'An unexpected error occurred.';
    }
  }
 
 // Update the password for the currently logged in user
  Future<String?> updatePassword(
      {required String currentPassword, required String newPassword}) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      return 'No user is currently logged in.';
    }
    try {
      // Re-authenticate using the current password to verify user identity
      await _supabase.auth.signInWithPassword(
        email: user.email!,
        password: currentPassword,
      );

      // Update to the new password
      await _supabase.auth.updateUser(UserAttributes(password: newPassword));
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'An unexpected error occurred.';
    }
  }

  // Update the display name for the current user
  Future<String?> updateUserName(String name) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      return 'No user is currently logged in.';
    }
    try {
      await _supabase.auth.updateUser(UserAttributes(data: {'name': name}));
      // Optional: store in a profiles table for easy querying
      try {
        await _supabase.from('profiles').upsert({'id': user.id, 'name': name});
      } catch (_) {
        // Ignore errors if the table doesn't exist or insert fails
      }
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'An unexpected error occurred.';
    }
  }

  // In case something went wrong here, go to the Platform-Specific Configuration files, for example "android/app/src/main/AndroidManifest.xml" or "ios/Runner/Info.plist"
  // Sign in with Google
  Future<String?> signInWithGoogle() async {
    try {
      // Different behavior for different platforms
      if (kIsWeb) {
        // For web, redirect to Google OAuth
        await _supabase.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: '${Uri.base.origin}/auth/callback',
        );
      } else {
        // For mobile, use deep linking
        await _supabase.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: 'com.thesis.floodapp://login-callback/',
        );
      }
      return null;
    } on AuthException catch (e) {
      print('Google Sign-in Auth Error: ${e.message}');
      return e.message;
    } catch (e) {
      print('Google Sign-in General Error: $e');
      return 'Failed to sign in with Google. Please try again.';
    }
  }

  //  Sign Out 
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // Clean up the subscription when the service is no longer needed.
  @override
  void dispose() {
    _authStateSubscription?.cancel();
    super.dispose();
  }
}