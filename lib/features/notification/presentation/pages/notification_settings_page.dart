import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../application/notification_service.dart';
import '../../application/notification_manager.dart';
import '../../domain/notification_model.dart';
import '../../domain/station_model.dart';
import '../widgets/station_selection_dialog.dart';

/// Notification settings page for configuring notification preferences
class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() => _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  static const MethodChannel _ringtoneChannel =
      MethodChannel('com.example.marikina_flood_forecast/ringtone_picker');
  @override
  void initState() {
    super.initState();
    // Load settings when page opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationService>().loadSettings();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Consumer<NotificationService>(
        builder: (context, notificationService, child) {
          final settings = notificationService.settings;
          final selectedStation = notificationService.getSelectedStation();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Water Level Updates Section
                _buildSectionCard(
                  context,
                  title: '🌊 Water Level Updates',
                  children: [
                    _buildSwitchTile(
                      title: 'Hourly Updates',
                      subtitle: 'Receive water level updates every hour',
                      value: settings.hourlyUpdatesEnabled,
                      onChanged: (value) => _updateSetting(
                        context,
                        hourlyUpdatesEnabled: value,
                      ),
                    ),
                    const Divider(),
                    _buildStationSelector(
                      context,
                      selectedStation: selectedStation,
                      onTap: () => _showStationSelectionDialog(context),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Emergency Alerts Section
                _buildSectionCard(
                  context,
                  title: '🚨 Emergency Alerts',
                  children: [
                    _buildSwitchTile(
                      title: 'Critical Flood Warnings',
                      subtitle: 'Alerts when water levels reach critical thresholds',
                      value: settings.criticalAlertsEnabled,
                      onChanged: (value) => _updateSetting(
                          context,
                          criticalAlertsEnabled: value,
                      ),
                    ),
                    _buildSwitchTile(
                      title: 'Flash Flood Alerts',
                      subtitle: 'Immediate alerts for sudden flood events',
                      value: settings.warningAlertsEnabled,
                      onChanged: (value) => _updateSetting(
                        context,
                        warningAlertsEnabled: value,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Delivery Methods Section
                _buildSectionCard(
                  context,
                  title: '📱 Delivery Methods',
                  children: [
                    _buildSwitchTile(
                      title: 'Push Notifications',
                      subtitle: 'Receive notifications on this device',
                      value: settings.pushNotificationsEnabled,
                      onChanged: (value) => _updateSetting(
                        context,
                        pushNotificationsEnabled: value,
                      ),
                    ),
                    _buildSwitchTile(
                      title: 'Email Notifications',
                      subtitle: 'Receive alerts via email',
                      value: settings.emailNotificationsEnabled,
                      onChanged: (value) => _updateSetting(
                        context,
                        emailNotificationsEnabled: value,
                      ),
                    ),
                    _buildSwitchTile(
                      title: 'SMS Alerts',
                      subtitle: 'Receive text message alerts',
                      value: settings.smsNotificationsEnabled,
                      onChanged: (value) => _updateSetting(
                        context,
                        smsNotificationsEnabled: value,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Notification Schedule Section
                _buildSectionCard(
                  context,
                  title: '⏰ Notification Schedule',
                  children: [
                    ListTile(
                      leading: const Icon(Icons.music_note),
                      title: const Text('Notification Sound'),
                      subtitle: Text(settings.selectedSoundTitle ?? 'Default'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => _pickSound(context),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: Theme.of(context).dividerColor),
                      ),
                    ),
                    _buildSwitchTile(
                      title: 'Vibration',
                      subtitle: 'Vibrate on notifications',
                      value: settings.vibrationEnabled,
                      onChanged: (value) => _updateSetting(
                        context,
                        vibrationEnabled: value,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Note: Notifications respect quiet hours (10:00 PM - 6:00 AM)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                const SizedBox(height: 16),

                // Test Button (for debugging)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _showTestNotification(context),
                    icon: const Icon(Icons.bug_report),
                    label: const Text('Test Notification'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Save Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _showSaveConfirmation(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Save Settings'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionCard(BuildContext context, {required String title, required List<Widget> children}) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
      activeColor: Theme.of(context).primaryColor,
    );
  }

  Widget _buildStationSelector(BuildContext context, {StationModel? selectedStation, required VoidCallback onTap}) {
    return ListTile(
      title: const Text('Selected Station'),
      subtitle: Text(selectedStation?.name ?? 'No station selected'),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
      leading: const Icon(Icons.location_on),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
    );
  }

  void _showStationSelectionDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => StationSelectionDialog(
        onStationSelected: (station) {
          _updateSetting(context, selectedStationId: station.id);
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void _updateSetting(BuildContext context, {
    bool? hourlyUpdatesEnabled,
    bool? warningAlertsEnabled,
    bool? criticalAlertsEnabled,
    bool? emailNotificationsEnabled,
    bool? pushNotificationsEnabled,
    bool? smsNotificationsEnabled,
    String? selectedStationId,
    bool? soundEnabled,
    bool? vibrationEnabled,
  }) {
    context.read<NotificationService>().updateSetting(
      hourlyUpdatesEnabled: hourlyUpdatesEnabled,
      warningAlertsEnabled: warningAlertsEnabled,
      criticalAlertsEnabled: criticalAlertsEnabled,
      emailNotificationsEnabled: emailNotificationsEnabled,
      pushNotificationsEnabled: pushNotificationsEnabled,
      smsNotificationsEnabled: smsNotificationsEnabled,
      selectedStationId: selectedStationId,
      soundEnabled: soundEnabled,
      vibrationEnabled: vibrationEnabled,
    );
  }

  Future<void> _pickSound(BuildContext context) async {
    try {
      final notificationService = context.read<NotificationService>();
      final existingUri = notificationService.settings.selectedSoundUri;

      final Map<dynamic, dynamic>? result = await _ringtoneChannel.invokeMethod(
        'pickSound',
        {'existingUri': existingUri},
      );

      if (result != null) {
        final uri = result['uri'] as String?;
        final title = result['title'] as String?;
        await notificationService.updateSetting(
          selectedSoundUri: uri,
          selectedSoundTitle: title,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Selected sound: ${title ?? 'Default'}')),
        );
        setState(() {});
      }
    } catch (e) {
      debugPrint('Error picking sound: $e');
    }
  }

  void _showSaveConfirmation(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Notification settings saved successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showTestNotification(BuildContext context) async {
    final notificationService = context.read<NotificationService>();
    final settings = notificationService.settings;
    final selectedStation = notificationService.getSelectedStation();

    // Create a test notification with current settings
    final testMessage = StringBuffer();
    testMessage.writeln('🧪 NOTIFICATION SETTINGS TEST');
    testMessage.writeln('');
    testMessage.writeln('📍 Selected Station: ${selectedStation?.name ?? 'None'}');
    testMessage.writeln('');
    testMessage.writeln('🌊 Water Level Updates: ${settings.hourlyUpdatesEnabled ? 'ON' : 'OFF'}');
    testMessage.writeln('🚨 Critical Alerts: ${settings.criticalAlertsEnabled ? 'ON' : 'OFF'}');
    testMessage.writeln('⚠️ Warning Alerts: ${settings.warningAlertsEnabled ? 'ON' : 'OFF'}');
    testMessage.writeln('');
    testMessage.writeln('📱 Push Notifications: ${settings.pushNotificationsEnabled ? 'ON' : 'OFF'}');
    testMessage.writeln('📧 Email Notifications: ${settings.emailNotificationsEnabled ? 'ON' : 'OFF'}');
    testMessage.writeln('💬 SMS Notifications: ${settings.smsNotificationsEnabled ? 'ON' : 'OFF'}');
    testMessage.writeln('');
    testMessage.writeln('🔊 Sound: ${settings.soundEnabled ? 'ON' : 'OFF'}');
    testMessage.writeln('📳 Vibration: ${settings.vibrationEnabled ? 'ON' : 'OFF'}');
    testMessage.writeln('');
    testMessage.writeln('⏰ Quiet Hours: ${settings.quietHoursStart != null && settings.quietHoursEnd != null ? 'Enabled' : 'Disabled'}');
    testMessage.writeln('');
    testMessage.writeln('✅ Settings loaded successfully!');

    // Ensure system notification permission is granted
    final permissionStatus = await Permission.notification.request();
    if (!permissionStatus.isGranted) {
      if (permissionStatus.isPermanentlyDenied) {
        await openAppSettings();
      }
      return;
    }

    // Send a system notification if permissions are available
    try {
      final notificationManager = NotificationManager();
      await notificationManager.initialize();

      final testNotification = NotificationModel(
       id: 'test_settings',
       title: '🧪 Notification Settings Test',
       message: 'Settings loaded successfully! Check the snackbar for details.',
       type: NotificationType.systemStatus,
       priority: NotificationPriority.normal,
       timestamp: DateTime.now(),
       stationId: 'test',
     );

      await notificationManager.showNotification(
        testNotification,
        androidSoundUri: settings.selectedSoundUri,
      );
    } catch (e) {
      debugPrint('Could not send system notification: $e');
    }
  }
}