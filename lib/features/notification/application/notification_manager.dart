import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../domain/notification_model.dart';
import '../domain/station_model.dart';
import 'notification_service.dart';
import 'package:marikina_flood_forecast/services/water_api_client.dart';
import 'package:marikina_flood_forecast/services/river_prediction_api_client.dart';

/// Service for managing notification scheduling and delivery
class NotificationManager {
  static const String _channelId = 'hydrocast_notifications';
  static const String _channelName = 'HydroCast Notifications';
  static const String _channelDescription = 'Water level and flood notifications';

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  final RiverPredictionApiClient _riverPredictionApiClient = RiverPredictionApiClient();
  NotificationService? _notificationService;

  Timer? _hourlyTimer;
  bool _isInitialized = false;
  final Map<String, Map<String, dynamic>> _lastForecasts = {};

  // Map notification station IDs to PAGASA obscd codes
  static const Map<String, String> _stationIdToObscd = {
    'nangka': '11103202',
    'san_mateo': '11103201',
    'montalban': '11102202',
    'tumana_bridge': '11103203',
    'sto_nino': '11104201',
  };

  /// Initialize the notification manager
  Future<void> initialize({NotificationService? notificationService}) async {
    if (_isInitialized) return;

    _notificationService = notificationService;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@drawable/hydrocast_logo');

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

    _hourlyTimer = Timer.periodic(const Duration(minutes: 1), (timer) async {
      final settingsService = _notificationService;
      if (settingsService != null && !settingsService.areNotificationsAllowed()) {
        debugPrint('Skipping notification for $stationId due to quiet hours.');
        return;
      }
      try {
        await sendHourlyUpdateNotification(stationId);
      } catch (e, stackTrace) {
        debugPrint('Hourly notification tick failed for $stationId: $e\n$stackTrace');
      }
    });
  }

  /// Stop hourly notifications
  void stopHourlyNotifications() {
    _hourlyTimer?.cancel();
    _hourlyTimer = null;
  }

  Future<Map<String, dynamic>> _buildForecast(String stationId) async {
    const int maxAttempts = 3;
    const Duration backoffStep = Duration(seconds: 2);
    dynamic lastError;

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      try {
        final prediction = await _riverPredictionApiClient.getStationPrediction(stationId);
        if (prediction == null) {
          return {
            'nextHour': null,
            'insight': 'Forecast unavailable. Will retry later.',
            'status': 'Unknown',
          };
        }

        final nextHour = prediction.getPrediction('1h');
        final insight = _buildForecastInsight(nextHour, prediction.alertLevels);
        final status = _deriveStatusFromForecast(nextHour, prediction.alertLevels);

        final result = {
          'nextHour': nextHour,
          'insight': insight,
          'status': status,
        };
        _lastForecasts[stationId] = result;
        return result;
      } catch (e, stackTrace) {
        lastError = e;
        debugPrint('Failed to fetch forecast for $stationId (attempt ${attempt + 1}/$maxAttempts): $e\n$stackTrace');
        if (attempt < maxAttempts - 1) {
          await Future.delayed(backoffStep * (attempt + 1));
        }
      }
    }

    final fallback = _lastForecasts[stationId];
    if (fallback != null) {
      debugPrint('Using cached forecast for $stationId due to repeated failures: $lastError');
      return fallback;
    }

    return _forecastUnavailablePayload();
  }

  Map<String, dynamic> _forecastUnavailablePayload() {
    return {
      'nextHour': null,
      'insight': 'Forecast unavailable due to a connection issue. Monitoring continues.',
      'status': 'Unknown',
    };
  }

  String _buildForecastInsight(double? nextHour, Map<String, double> alertLevels) {
    if (nextHour == null) {
      return 'Next-hour forecast unavailable. Monitoring continues.';
    }

    final alert = alertLevels['alert'];
    final alarm = alertLevels['alarm'];
    final critical = alertLevels['critical'];

    if (critical != null && nextHour >= critical) {
      return 'Forecast exceeds CRITICAL threshold. Immediate evacuation preparations recommended.';
    }

    if (alarm != null && nextHour >= alarm) {
      return 'Forecast reaches ALARM level. High risk of severe flooding—monitor closely.';
    }

    if (alert != null && nextHour >= alert) {
      return 'Forecast meets ALERT threshold. Expect elevated water levels; prepare accordingly.';
    }

    if (alert != null) {
      final gap = alert - nextHour;
      if (gap <= 0.3) {
        return 'Forecast remains below alert threshold but is within ${gap.toStringAsFixed(2)} m—stay vigilant.';
      }
      if (gap <= 0.6) {
        return 'Forecast is ${gap.toStringAsFixed(2)} m below alert threshold. Continue monitoring conditions.';
      }
      return 'Forecast is safely below alert threshold. No immediate risk expected in the next hour.';
    }

    return 'Forecast remains below known thresholds for the next hour.';
  }

  String _deriveStatusFromForecast(double? nextHour, Map<String, double> alertLevels) {
    if (nextHour == null) return 'Status: Unknown';
    final alert = alertLevels['alert'];
    final alarm = alertLevels['alarm'];
    final critical = alertLevels['critical'];

    if (critical != null && nextHour >= critical) {
      return 'Status: Critical';
    }
    if (alarm != null && nextHour >= alarm) {
      return 'Status: Alarm';
    }
    if (alert != null && nextHour >= alert) {
      return 'Status: Alert';
    }
    return 'Status: Normal';
  }

  String _composeNotificationBody(
    StationModel station,
    double? waterLevel,
    double? forecast,
    String forecastInsight,
    String status,
  ) {
    final levelString = waterLevel != null ? '${waterLevel.toStringAsFixed(2)} m' : 'N/A';
    final forecastString = forecast != null ? '${forecast.toStringAsFixed(2)} m' : 'N/A';
    final timeString = _formatTime(DateTime.now());

    return '📍 Station: ${station.name}\n'
        '⏰ Time: $timeString\n'
        '📏 Current Level: $levelString\n'
        '📊 Next 1h Forecast: $forecastString\n'
        '$status\n'
        '📝 $forecastInsight';
  }

  Future<void> sendHourlyUpdateNotification(String stationId, {String? androidSoundUri}) async {
    try {
      final station = StationList.getStationById(stationId);
      if (station == null) return;

      final waterLevel = await _getCurrentWaterLevel(stationId);
      final forecastData = await _buildForecast(stationId);
      final forecastLevel = forecastData['nextHour'] as double?;
      final forecastInsight = forecastData['insight'] as String;
      final forecastStatus = forecastData['status'] as String;

      final notification = NotificationModel(
        id: 'hourly_${DateTime.now().millisecondsSinceEpoch}',
        title: '🌊 HydroCast Water Level Update',
        message: _composeNotificationBody(
          station,
          waterLevel,
          forecastLevel,
          forecastInsight,
          forecastStatus,
        ),
        type: NotificationType.hourlyUpdate,
        priority: NotificationPriority.normal,
        timestamp: DateTime.now(),
        stationId: stationId,
        waterLevel: waterLevel,
      );

      await showNotification(notification, androidSoundUri: androidSoundUri);
    } catch (e, stackTrace) {
      debugPrint('Failed to send hourly notification for $stationId: $e\n$stackTrace');
    }
  }

  Future<Map<String, dynamic>?> _checkForecastForThresholds(StationModel station) async {
    final prediction = await _riverPredictionApiClient.getStationPrediction(station.id);
    if (prediction == null) return null;
    final nextHour = prediction.getPrediction('1h');
    if (nextHour == null) return null;

    final status = _deriveStatusFromForecast(nextHour, prediction.alertLevels);
    return {
      'forecast': nextHour,
      'status': status,
    };
  }

  String _buildWarningMessage(StationModel station, double waterLevel, String status) {
    return '📍 Station: ${station.name}\n'
        '🚨 WARNING LEVEL DETECTED\n'
        '📏 Current Level: ${waterLevel.toStringAsFixed(1)}m\n'
        '$status\n'
        '⚡ Status: Above Warning Threshold\n\n'
        '🚨 Action: Monitor conditions closely\n'
        '📞 Contact: Emergency Services';
  }

  Future<void> sendWarningNotification(String stationId, double waterLevel) async {
    final station = StationList.getStationById(stationId);
    if (station == null) return;

    final forecastData = await _checkForecastForThresholds(station) ?? {};
    final status = forecastData['status'] as String? ?? 'Status: Alert';

    final notification = NotificationModel(
      id: 'warning_${DateTime.now().millisecondsSinceEpoch}',
      title: '⚠️ HydroCast Flood Warning',
      message: _buildWarningMessage(station, waterLevel, status),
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
           '🚨 Action: Monitor conditions closely\n'
           '📞 Contact: Emergency Services';
  }

  Future<void> sendCriticalNotification(String stationId, double waterLevel) async {
    final station = StationList.getStationById(stationId);
    if (station == null) return;

    final forecastData = await _checkForecastForThresholds(station) ?? {};
    final status = forecastData['status'] as String? ?? 'Status: Critical';

    final notification = NotificationModel(
      id: 'critical_${DateTime.now().millisecondsSinceEpoch}',
      title: '🚨 HydroCast Critical Alert',
      message: _buildCriticalNotificationMessage(station, waterLevel, status),
      type: NotificationType.criticalAlert,
      priority: NotificationPriority.critical,
      timestamp: DateTime.now(),
      stationId: stationId,
      waterLevel: waterLevel,
    );

    await showNotification(notification);
  }

  /// Build the message for critical notification
  String _buildCriticalNotificationMessage(StationModel station, double waterLevel, String status) {
    return '📍 Station: ${station.name}\n'
        '💀 CRITICAL FLOOD LEVEL\n'
        '📏 Current Level: ${waterLevel.toStringAsFixed(1)}m\n'
        '$status\n'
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