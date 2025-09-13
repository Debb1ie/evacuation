import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:marikina_flood_forecast/features/auth/application/auth_service.dart';
import 'package:marikina_flood_forecast/features/profile/application/settings_view_model.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/measurement_units_page.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/update_personal_info_page.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/widgets/settings_toggle_tile.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/change_password_page.dart';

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
                _buildSectionHeader('General Settings'),
                SettingsToggleTile(
                  title: 'Time Format (24-hour)',
                  value: model.timeFormat24h,
                  onChanged: model.setTimeFormat,
                ),
                SettingsToggleTile(
                  title: 'Location Settings',
                  subtitle: 'Access current location',
                  value: model.locationServicesEnabled,
                  onChanged: model.setLocationServices,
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
                _buildAccountButton(context, 'Measurement Units', () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      // Use ChangeNotifierProvider.value to provide the existing model to the new page.
                      builder: (_) => ChangeNotifierProvider.value(
                        value: model,
                        child: const MeasurementUnitsPage(),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 32),
                 ElevatedButton(
                  onPressed: () async {
                    context.read<AuthService>().signOut();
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
