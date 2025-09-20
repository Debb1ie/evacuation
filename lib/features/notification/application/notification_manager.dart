import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../domain/notification_model.dart';
import '../domain/station_model.dart';
import 'package:marikina_flood_forecast/services/water_api_client.dart';

/// Service for managing notification scheduling and delivery
class NotificationManager {
  static const String _channelId = 'hydrocast_notifications';
  static const String _channelName = 'HydroCast Notifications';
  static const String _channelDescription = 'Water level and flood notifications';

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Timer? _hourlyTimer;
  bool _isInitialized = false;

  // Map notification station IDs to PAGASA obscd codes
  static const Map<String, String> _stationIdToObscd = {
    'nangka': '11103202',
    'san_mateo': '11103201',
    'montalban': '11102202',
    'tumana_bridge': '11103203',
    'sto_nino': '11104201',
  };

  /// Initialize the notification manager
  Future<void> initialize() async {
    if (_isInitialized) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@drawable/ic_notification_hydrocast');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestSoundPermission: true,
      requestBadgePermission: true,
      requestAlertPermission: true,
    );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create notification channel for Android
    await _createNotificationChannel();

    _isInitialized = true;
  }

  /// Create notification channel for Android
  Future<void> _createNotificationChannel() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.high,
      enableVibration: true,
      playSound: true,
    );

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Start hourly notifications for the selected station
  Future<void> startHourlyNotifications(String stationId) async {
    stopHourlyNotifications(); // Stop any existing timer

    _hourlyTimer = Timer.periodic(const Duration(hours: 1), (timer) async {
      await sendHourlyUpdateNotification(stationId);
    });
  }

  /// Stop hourly notifications
  void stopHourlyNotifications() {
    _hourlyTimer?.cancel();
    _hourlyTimer = null;
  }

  /// Send hourly water level update notification
  Future<void> sendHourlyUpdateNotification(String stationId, {String? androidSoundUri}) async {
    final station = StationList.getStationById(stationId);
    if (station == null) return;

    // Get current water level (this would normally come from your API)
    final waterLevel = await _getCurrentWaterLevel(stationId);

    final notification = NotificationModel(
      id: 'hourly_${DateTime.now().millisecondsSinceEpoch}',
      title: '🌊 HydroCast Water Level Update',
      message: _buildHourlyNotificationMessage(station, waterLevel),
      type: NotificationType.hourlyUpdate,
      priority: NotificationPriority.normal,
      timestamp: DateTime.now(),
      stationId: stationId,
      waterLevel: waterLevel,
    );

    await showNotification(notification, androidSoundUri: androidSoundUri);
  }

  /// Build the message for hourly notification
  String _buildHourlyNotificationMessage(StationModel station, double? waterLevel) {
    final timeString = _formatTime(DateTime.now());
    final levelString = waterLevel != null ? '${waterLevel.toStringAsFixed(1)}m' : 'N/A';
    final status = station.getStatus(waterLevel);

    return '📍 Station: ${station.name}\n'
           '⏰ Time: $timeString\n'
           '📏 Current Level: $levelString\n'
           '📊 Status: ${status.displayName}';
  }

  /// Send warning notification
  Future<void> sendWarningNotification(String stationId, double waterLevel) async {
    final station = StationList.getStationById(stationId);
    if (station == null) return;

    final notification = NotificationModel(
      id: 'warning_${DateTime.now().millisecondsSinceEpoch}',
      title: '⚠️ HydroCast Flood Warning',
      message: _buildWarningNotificationMessage(station, waterLevel),
      type: NotificationType.warningAlert,
      priority: NotificationPriority.high,
      timestamp: DateTime.now(),
      stationId: stationId,
      waterLevel: waterLevel,
    );

    await showNotification(notification);
  }

  /// Build the message for warning notification
  String _buildWarningNotificationMessage(StationModel station, double waterLevel) {
    return '📍 Station: ${station.name}\n'
           '🚨 WARNING LEVEL DETECTED\n'
           '📏 Current Level: ${waterLevel.toStringAsFixed(1)}m\n'
           '⚡ Status: Above Warning Threshold\n\n'
           '🚨 Immediate Action Required\n'
           '📞 Contact: Emergency Services';
  }

  /// Send critical notification
  Future<void> sendCriticalNotification(String stationId, double waterLevel) async {
    final station = StationList.getStationById(stationId);
    if (station == null) return;

    final notification = NotificationModel(
      id: 'critical_${DateTime.now().millisecondsSinceEpoch}',
      title: '🚨 HydroCast Critical Alert',
      message: _buildCriticalNotificationMessage(station, waterLevel),
      type: NotificationType.criticalAlert,
      priority: NotificationPriority.critical,
      timestamp: DateTime.now(),
      stationId: stationId,
      waterLevel: waterLevel,
    );

    await showNotification(notification);
  }

  /// Build the message for critical notification
  String _buildCriticalNotificationMessage(StationModel station, double waterLevel) {
    return '📍 Station: ${station.name}\n'
           '💀 CRITICAL FLOOD LEVEL\n'
           '📏 Current Level: ${waterLevel.toStringAsFixed(1)}m\n'
           '☠️ Status: Critical - Evacuate Now\n\n'
           '🚨 EVACUATION ORDER\n'
           '🚪 Leave immediately';
  }

  /// Show notification using the plugin
  Future<void> showNotification(
    NotificationModel notification, {
    String? androidSoundUri,
  }) async {
    // Determine channel to use (default or per-sound)
    String channelIdToUse = _channelId;
    String channelNameToUse = _channelName;

    if (androidSoundUri != null && androidSoundUri.isNotEmpty) {
      // Create a deterministic channel id for the selected sound
      channelIdToUse = '${_channelId}_custom_${androidSoundUri.hashCode}';
      channelNameToUse = '$_channelName (Custom)';

      // Create/update channel with custom sound on Android
      final androidPlugin = _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin != null) {
        // Use a per-sound channel so Android honors the selected tone
        final channel = AndroidNotificationChannel(
          channelIdToUse,
          channelNameToUse,
          description: _channelDescription,
          importance: Importance.high,
          enableVibration: true,
          playSound: true,
          // Use the string-based constructor to avoid UriAndroidNotificationUri symbol
          sound: UriAndroidNotificationSound(androidSoundUri),
          audioAttributesUsage: AudioAttributesUsage.notification,
        );
        await androidPlugin.createNotificationChannel(channel);
      }
    } else {
      // Ensure the default channel exists
      await _createNotificationChannel();
    }

    final AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          channelIdToUse,
          channelNameToUse,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
          enableVibration: true,
          playSound: true,
          // For custom channels Android uses the sound attached to the channel.
          styleInformation: const BigTextStyleInformation(''),
        );

    const DarwinNotificationDetails iOSPlatformChannelSpecifics =
        DarwinNotificationDetails(
          presentSound: true,
          presentBadge: true,
          presentAlert: true,
        );

    final NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: iOSPlatformChannelSpecifics,
    );

    await _flutterLocalNotificationsPlugin.show(
      notification.hashCode,
      notification.title,
      notification.message,
      platformChannelSpecifics,
      payload: notification.id,
    );
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap - could navigate to specific station or page
    debugPrint('Notification tapped: ${response.payload}');
  }

  /// Get current water level from PAGASA API
  Future<double?> _getCurrentWaterLevel(String stationId) async {
    final obscd = _stationIdToObscd[stationId];
    if (obscd == null) return null;

    try {
      final client = WaterApiClient();
      final list = await client.fetchRecent(obscd, 1);
      client.close();

      if (list.isEmpty) return null;
      final raw = list.last['wl']?.toString() ?? '';
      final cleaned = raw.replaceAll(RegExp(r'[^0-9.\-+]'), '');
      double? level = double.tryParse(cleaned);
      if (level == null || level.isNaN || level.isInfinite) return null;
      if (level < 0) level = 0;
      return level;
    } catch (_) {
      return null;
    }
  }

  /// Format time for display
  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  /// Check if notifications are enabled
  bool get isInitialized => _isInitialized;

  /// Dispose of resources
  void dispose() {
    stopHourlyNotifications();
  }
}