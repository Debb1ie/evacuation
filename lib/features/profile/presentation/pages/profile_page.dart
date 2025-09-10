
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:marikina_flood_forecast/features/auth/application/auth_service.dart';
import 'package:marikina_flood_forecast/features/profile/application/settings_view_model.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/widgets/settings_toggle_tile.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SettingsViewModel(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Settings'),
        ),
        body: Consumer<SettingsViewModel>(
          builder: (context, model, child) {
            return ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                _buildSectionHeader('Notifications'),
                SettingsToggleTile(
                  title: 'Email Alerts',
                  value: model.emailAlerts,
                  onChanged: model.setEmailAlerts,
                ),
                SettingsToggleTile(
                  title: 'SMS Alerts',
                  value: model.smsAlerts,
                  onChanged: model.setSmsAlerts,
                ),
                SettingsToggleTile(
                  title: 'Push Notifications',
                  value: model.pushNotifications,
                  onChanged: model.setPushNotifications,
                ),
                const SizedBox(height: 24),
                _buildSectionHeader('Display Preferences'),
                _buildFontSizeSlider(context, model),
                const SizedBox(height: 24),
                 _buildSectionHeader('Theme Color'),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildThemeButton(context, 'Light', Icons.wb_sunny, true),
                    _buildThemeButton(context, 'Dark', Icons.nightlight_round, false),
                  ],
                ),
                const SizedBox(height: 24),
                _buildSectionHeader('Account Management'),
                const SizedBox(height: 8),
                _buildAccountButton(context, 'Change Password', () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const ChangePasswordPage()));
                }),
                const SizedBox(height: 8),
                _buildAccountButton(context, 'Update Personal Info', () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const UpdatePersonalInfoPage()));
                }),
                const SizedBox(height: 8),
                _buildAccountButton(context, 'Measurement Units', () {}),
                const SizedBox(height: 32),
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red, // Making it stand out
                  ),
                  child: const Text('Sign Out'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildFontSizeSlider(BuildContext context, SettingsViewModel model) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Font Size'),
        Slider(
          value: model.fontSize,
          min: 10.0,
          max: 20.0,
          divisions: 5,
          label: model.fontSize.round().toString(),
          onChanged: model.setFontSize,
          activeColor: Colors.green,
        ),
      ],
    );
  }

  Widget _buildThemeButton(BuildContext context, String title, IconData icon, bool isSelected) {
    return Column(
      children: [
        Icon(icon, size: 32, color: isSelected ? Colors.green : Colors.grey),
        const SizedBox(height: 4),
        Text(title, style: TextStyle(color: isSelected ? Colors.green : Colors.grey)),
      ],
    );
  }

  Widget _buildAccountButton(BuildContext context, String title, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
      child: Text(title),
    );
  }
}

class UpdatePersonalInfoPage extends StatelessWidget {
  const UpdatePersonalInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Update Personal Info'),
      ),
      body: const Center(
        child: Text('Update Personal Info Page'),
      ),
    );
  }
}

class ChangePasswordPage extends StatelessWidget {
  const ChangePasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Change Password'),
      ),
      body: const Center(
        child: Text('Change Password Page'),
      ),
    );
  }
}
