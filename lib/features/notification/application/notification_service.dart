import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/notification_model.dart';
import '../domain/station_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Service for managing notification settings and preferences
class NotificationService extends ChangeNotifier {
  static const String _settingsKey = 'notification_settings';
  static const String _selectedStationKey = 'selected_station';

  NotificationSettings _settings = const NotificationSettings();
  String? _selectedStationId;
  static const _kSelectedSoundUriKey = 'selected_sound_uri';
  static const _kSelectedSoundTitleKey = 'selected_sound_title';

  final SupabaseClient _supabase = Supabase.instance.client;

  NotificationSettings get settings => _settings;
  String? get selectedStationId => _selectedStationId;

  /// Load notification settings from shared preferences
  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    _settings = NotificationSettings(
      hourlyUpdatesEnabled: prefs.getBool('hourly_updates') ?? true,
      warningAlertsEnabled: prefs.getBool('warning_alerts') ?? true,
      criticalAlertsEnabled: prefs.getBool('critical_alerts') ?? true,
      systemNotificationsEnabled: prefs.getBool('system_notifications') ?? true,
      emailNotificationsEnabled: prefs.getBool('email_notifications') ?? false,
      pushNotificationsEnabled: prefs.getBool('push_notifications') ?? true,
      smsNotificationsEnabled: prefs.getBool('sms_notifications') ?? false,
      selectedStationId: prefs.getString(_selectedStationKey),
      soundEnabled: prefs.getBool('sound_enabled') ?? true,
      vibrationEnabled: prefs.getBool('vibration_enabled') ?? true,
      selectedSoundUri: prefs.getString(_kSelectedSoundUriKey),
      selectedSoundTitle: prefs.getString(_kSelectedSoundTitleKey),
    );

    _selectedStationId = prefs.getString(_selectedStationKey);
    notifyListeners();
  }

  /// Save notification settings to shared preferences
  Future<void> saveSettings(NotificationSettings newSettings) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool('hourly_updates', newSettings.hourlyUpdatesEnabled);
    await prefs.setBool('warning_alerts', newSettings.warningAlertsEnabled);
    await prefs.setBool('critical_alerts', newSettings.criticalAlertsEnabled);
    await prefs.setBool('system_notifications', newSettings.systemNotificationsEnabled);
    await prefs.setBool('email_notifications', newSettings.emailNotificationsEnabled);
    await prefs.setBool('push_notifications', newSettings.pushNotificationsEnabled);
    await prefs.setBool('sms_notifications', newSettings.smsNotificationsEnabled);
    await prefs.setBool('sound_enabled', newSettings.soundEnabled);
    await prefs.setBool('vibration_enabled', newSettings.vibrationEnabled);
    if (newSettings.selectedSoundUri != null) {
      await prefs.setString(_kSelectedSoundUriKey, newSettings.selectedSoundUri!);
    } else {
      await prefs.remove(_kSelectedSoundUriKey);
    }
    if (newSettings.selectedSoundTitle != null) {
      await prefs.setString(_kSelectedSoundTitleKey, newSettings.selectedSoundTitle!);
    } else {
      await prefs.remove(_kSelectedSoundTitleKey);
    }

    if (newSettings.selectedStationId != null) {
      await prefs.setString(_selectedStationKey, newSettings.selectedStationId!);
    } else {
      await prefs.remove(_selectedStationKey);
    }

    _settings = newSettings;
    _selectedStationId = newSettings.selectedStationId;

    await _syncWithSupabase();
    notifyListeners();
  }

  Future<void> _syncWithSupabase() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final payload = {
      'user_id': user.id,
      'email': user.email,
      'station_id': _selectedStationId,
      'hourly_enabled': _settings.hourlyUpdatesEnabled,
      'email_enabled': _settings.emailNotificationsEnabled,
      'updated_at': DateTime.now().toIso8601String(),
    };

    try {
      await _supabase
          .from('notification_preferences')
          .upsert(payload, onConflict: 'user_id');
    } on PostgrestException catch (e) {
      debugPrint('Failed to sync notification preferences: ${e.message}');
    } catch (e) {
      debugPrint('Unexpected error syncing notification preferences: $e');
    }
  }

  /// Update specific setting
  Future<void> updateSetting({
    bool? hourlyUpdatesEnabled,
    bool? warningAlertsEnabled,
    bool? criticalAlertsEnabled,
    bool? systemNotificationsEnabled,
    bool? emailNotificationsEnabled,
    bool? pushNotificationsEnabled,
    bool? smsNotificationsEnabled,
    String? selectedStationId,
    bool? soundEnabled,
    bool? vibrationEnabled,
    String? selectedSoundUri,
    String? selectedSoundTitle,
  }) async {
    final newSettings = _settings.copyWith(
      hourlyUpdatesEnabled: hourlyUpdatesEnabled,
      warningAlertsEnabled: warningAlertsEnabled,
      criticalAlertsEnabled: criticalAlertsEnabled,
      systemNotificationsEnabled: systemNotificationsEnabled,
      emailNotificationsEnabled: emailNotificationsEnabled,
      pushNotificationsEnabled: pushNotificationsEnabled,
      smsNotificationsEnabled: smsNotificationsEnabled,
      selectedStationId: selectedStationId,
      soundEnabled: soundEnabled,
      vibrationEnabled: vibrationEnabled,
      selectedSoundUri: selectedSoundUri,
      selectedSoundTitle: selectedSoundTitle,
    );

    await saveSettings(newSettings);
  }

  /// Set selected station
  Future<void> setSelectedStation(String stationId) async {
    await updateSetting(selectedStationId: stationId);
  }

  /// Get the currently selected station
  StationModel? getSelectedStation() {
    return _selectedStationId != null
        ? StationList.getStationById(_selectedStationId!)
        : null;
  }

  /// Check if a notification type is enabled
  bool isNotificationTypeEnabled(NotificationType type) {
    switch (type) {
      case NotificationType.hourlyUpdate:
        return _settings.hourlyUpdatesEnabled;
      case NotificationType.warningAlert:
        return _settings.warningAlertsEnabled;
      case NotificationType.criticalAlert:
        return _settings.criticalAlertsEnabled;
      case NotificationType.stationChange:
      case NotificationType.systemStatus:
        return _settings.systemNotificationsEnabled;
    }
  }

  /// Check if notifications are allowed at current time
  bool areNotificationsAllowed() {
    return _settings.isNotificationAllowed(DateTime.now());
  }

  /// Get notification delivery methods
  List<NotificationDeliveryMethod> getEnabledDeliveryMethods() {
    final methods = <NotificationDeliveryMethod>[];

    if (_settings.pushNotificationsEnabled) {
      methods.add(NotificationDeliveryMethod.push);
    }
    if (_settings.emailNotificationsEnabled) {
      methods.add(NotificationDeliveryMethod.email);
    }
    if (_settings.smsNotificationsEnabled) {
      methods.add(NotificationDeliveryMethod.sms);
    }

    return methods;
  }
}

/// Delivery methods for notifications
enum NotificationDeliveryMethod {
  push('Push Notification'),
  email('Email'),
  sms('SMS');

  const NotificationDeliveryMethod(this.displayName);
  final String displayName;
}