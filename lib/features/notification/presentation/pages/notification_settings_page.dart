import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../application/notification_service.dart';
import '../../application/notification_manager.dart';
import '../../application/email_notification_service.dart';
import '../../application/notification_permissions_service.dart';
import '../../domain/notification_model.dart';
import '../../domain/station_model.dart';
import '../widgets/station_selection_dialog.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Notification settings page for configuring notification preferences
class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() => _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  static const MethodChannel _ringtoneChannel =
      MethodChannel('com.example.marikina_flood_forecast/ringtone_picker');
  bool _isSendingEmail = false;
  @override
  void initState() {
    super.initState();
    // Load settings when page opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationService>().loadSettings();
      context.read<NotificationPermissionsService>().checkPermissions();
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
      body: Consumer2<NotificationService, NotificationPermissionsService>(
        builder: (context, notificationService, permissionService, child) {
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
                      subtitle: const Text('Receive water level updates every hour'),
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
                      subtitle: const Text('Alerts when water levels reach critical thresholds'),
                      value: settings.criticalAlertsEnabled,
                      onChanged: (value) => _updateSetting(
                        context,
                        criticalAlertsEnabled: value,
                      ),
                    ),
                    _buildSwitchTile(
                      title: 'Flash Flood Alerts',
                      subtitle: const Text('Immediate alerts for sudden flood events'),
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
                    _buildPushToggle(
                      context,
                      settings: settings,
                      permissionService: permissionService,
                    ),
                    _buildSwitchTile(
                      title: 'Email Notifications',
                      subtitle: const Text('Receive alerts via email'),
                      value: settings.emailNotificationsEnabled,
                      onChanged: (value) => _updateSetting(
                        context,
                        emailNotificationsEnabled: value,
                      ),
                    ),
                    _buildSwitchTile(
                      title: 'SMS Alerts',
                      subtitle: const Text('Receive text message alerts'),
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
                      subtitle: const Text('Vibrate on notifications'),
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
                        color: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.color
                            ?.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isSendingEmail
                        ? null
                        : () => _sendTestEmail(context),
                    icon: _isSendingEmail
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.email_outlined),
                    label: Text(
                      _isSendingEmail ? 'Sending...' : 'Send Test Email',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),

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
    required Widget subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    final theme = Theme.of(context);
    return SwitchListTile(
      title: Text(title),
      subtitle: subtitle,
      value: value,
      onChanged: onChanged,
      activeThumbColor: theme.colorScheme.primary,
      activeTrackColor: theme.colorScheme.primary.withValues(alpha: 0.4),
    );
  }

  Widget _buildPushToggle(
    BuildContext context, {
    required NotificationSettings settings,
    required NotificationPermissionsService permissionService,
  }) {
    final theme = Theme.of(context);
    final notificationService = context.read<NotificationService>();
    final isPermissionGranted = permissionService.notificationsPermission;
    final bool value = isPermissionGranted && settings.pushNotificationsEnabled;

    return SwitchListTile(
      title: const Text('Push Notifications'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isPermissionGranted
                ? 'Receive notifications on this device'
                : 'Enable system notifications to receive alerts',
          ),
          if (!isPermissionGranted)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () async {
                  await permissionService.openAppSettings();
                  if (!mounted) return;
                  await permissionService.checkPermissions();
                  setState(() {});
                },
                child: const Text('Open system settings'),
              ),
            ),
        ],
      ),
      value: value,
      onChanged: (shouldEnable) async {
        if (shouldEnable) {
          if (!permissionService.notificationsPermission) {
            final granted = await permissionService.requestNotificationPermission();
            if (!granted) {
              await permissionService.openAppSettings();
              if (!mounted) return;
              await permissionService.checkPermissions();
              setState(() {});
              return;
            }
          }
          await notificationService.updateSetting(pushNotificationsEnabled: true);
        } else {
          await notificationService.updateSetting(pushNotificationsEnabled: false);
        }

        if (!mounted) return;
        setState(() {});
      },
      activeThumbColor: theme.colorScheme.primary,
      activeTrackColor: theme.colorScheme.primary.withValues(alpha: 0.4),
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

  void _showSaveConfirmation(BuildContext context) async {
    final ns = context.read<NotificationService>();
    await ns.saveSettings(ns.settings);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ns.settings.hourlyUpdatesEnabled &&
                  ns.settings.emailNotificationsEnabled
              ? 'Settings saved. You will receive hourly email updates when a station is selected.'
              : 'Settings saved.',
        ),
      ),
    );
    context.pop();
  }

  void _showTestNotification(BuildContext context) async {
    final notificationService = context.read<NotificationService>();
    final settings = notificationService.settings;
    final selectedStation = notificationService.getSelectedStation();

    if (selectedStation == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a station first.')),
      );
      return;
    }

    // Ensure system notification permission is granted
    final permissionsService = context.read<NotificationPermissionsService>();
    final granted = await permissionsService.requestNotificationPermission();
      if (!granted) {
        await permissionsService.openAppSettings();
        if (!mounted) return;
        await permissionsService.checkPermissions();
        setState(() {});
        return;
      }

    // Send real-time water level notification for the selected station
    try {
      final notificationManager = NotificationManager();
      await notificationManager.initialize();
      await notificationManager.sendHourlyUpdateNotification(
        selectedStation.id,
        androidSoundUri: settings.selectedSoundUri,
      );
    } catch (e) {
      debugPrint('Could not send system notification: $e');
    }
  }

  Future<void> _sendTestEmail(BuildContext context) async {
    final notificationService = context.read<NotificationService>();
    final emailService = context.read<EmailNotificationService>();
    final selectedStation = notificationService.getSelectedStation();
    final userEmail = Supabase.instance.client.auth.currentUser?.email;

    if (selectedStation == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a station before sending an email.')),
      );
      return;
    }

    if (userEmail == null || userEmail.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to send email: no authenticated user email found.')),
      );
      return;
    }

    setState(() => _isSendingEmail = true);
    try {
      final result = await emailService.sendTestEmail(
        station: selectedStation,
        recipientEmail: userEmail,
      );
      if (!mounted) return;
      final levelDisplay = result.waterLevel != null
          ? '${result.waterLevel!.toStringAsFixed(2)} m'
          : 'Not Available';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Test email sent to $userEmail for ${result.station.name} (Level: $levelDisplay, Status: ${result.status.displayName}). Check the forecast card for the 1-hour outlook.',
          ),
        ),
      );
    } on EmailNotificationException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send email: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSendingEmail = false);
      }
    }
  }
}