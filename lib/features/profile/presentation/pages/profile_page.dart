import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:marikina_flood_forecast/features/auth/application/auth_service.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'User Profile Page',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                // This will log the user out and the router will automatically
                // send them back to the WelcomePage.
                // If ever supabase is working, try to work on this line of code...
                // await Supabase.instance.client.auth.signOut();

                // ...otherwise, try to use this fake auth method.
                // Use the AuthService to log out
                context.read<AuthService>().logout();
              },
              child: const Text('Sign Out'),
            )
          ],
        ),
      ),
    );
  }
}