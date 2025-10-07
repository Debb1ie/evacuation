import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:marikina_flood_forecast/features/auth/application/auth_service.dart';
import 'package:marikina_flood_forecast/features/profile/application/settings_view_model.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/measurement_units_page.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/update_personal_info_page.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/widgets/settings_toggle_tile.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/change_password_page.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/weather_info_page.dart';
import 'package:marikina_flood_forecast/features/notification/presentation/pages/notification_settings_page.dart';
import 'package:go_router/go_router.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                const SizedBox(height: 8),
                _buildAccountButton(context, 'Advanced Notification Settings', () {
                  context.push('/notification-settings');
                }),
                const SizedBox(height: 24),
                _buildSectionHeader('Theme Color'),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildThemeOption(
                      context,
                      'Default',
                      Icons.brightness_auto,
                      ThemeMode.system,
                      model.themeMode,
                      model.setThemeMode,
                    ),
                    const SizedBox(width: 12),
                    _buildThemeOption(
                      context,
                      'Light',
                      Icons.wb_sunny,
                      ThemeMode.light,
                      model.themeMode,
                      model.setThemeMode,
                    ),
                    const SizedBox(width: 12),
                    _buildThemeOption(
                      context,
                      'Dark',
                      Icons.nightlight_round,
                      ThemeMode.dark,
                      model.themeMode,
                      model.setThemeMode,
                    ),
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
                  onChanged: (enabled) async {
                    if (enabled) {
                      // Request permission when enabling location services
                      final granted = await model.requestLocationPermission();
                      if (!granted) {
                        // If permission denied, don't enable the setting
                        debugPrint('Location permission denied, keeping setting OFF');
                        return;
                      }
                    }
                    // Update the setting
                    model.setLocationServices(enabled);
                  },
                ),
                const SizedBox(height: 24),
                _buildAccountButton(context, 'Weather Data Guide', () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const WeatherInfoPage(),
                    ),
                  );
                }),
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

 Widget _buildThemeOption(
    BuildContext context,
    String title,
    IconData icon,
    ThemeMode mode,
    ThemeMode selectedMode,
    ValueChanged<ThemeMode> onSelected,
  ) {
    final isSelected = selectedMode == mode;
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      child: InkWell(
        onTap: () => onSelected(mode),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color:
                isSelected ? colorScheme.primary.withOpacity(0.1) : Colors.transparent,
            border: Border.all(
              color: isSelected ? colorScheme.primary : colorScheme.outline,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isSelected
                    ? colorScheme.primary
                    : colorScheme.onSurface.withOpacity(0.6),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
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
