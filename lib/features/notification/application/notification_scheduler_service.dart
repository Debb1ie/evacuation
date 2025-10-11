import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:marikina_flood_forecast/features/auth/application/auth_service.dart';
import 'package:marikina_flood_forecast/features/notification/application/email_notification_service.dart';
import 'notification_manager.dart';
import 'notification_service.dart';
import '../domain/station_model.dart';
import 'package:marikina_flood_forecast/services/river_prediction_api_client.dart';

/// Service for scheduling and coordinating notifications
class NotificationSchedulerService extends ChangeNotifier {
  final NotificationService _notificationService;
  final NotificationManager _notificationManager;
  final EmailNotificationService _emailNotificationService;
  final AuthService _authService;
  final RiverPredictionApiClient _riverPredictionApiClient = RiverPredictionApiClient();

  Timer? _thresholdCheckTimer;
  Timer? _emailTimer;
  bool _isActive = false;

  NotificationSchedulerService({
    required NotificationService notificationService,
    required NotificationManager notificationManager,
    required EmailNotificationService emailNotificationService,
    required AuthService authService,
  })  : _notificationService = notificationService,
        _notificationManager = notificationManager,
        _emailNotificationService = emailNotificationService,
        _authService = authService;

  /// Initialize the scheduler service
  Future<void> initialize() async {
    await _notificationManager.initialize();

    // Listen to settings changes
    _notificationService.addListener(_onSettingsChanged);

    // Load initial settings
    await _notificationService.loadSettings();

    notifyListeners();
  }

  /// Start the notification scheduler
  Future<void> start() async {
    if (_isActive) return;

    await _notificationManager.initialize();

    // Start hourly notifications if enabled
    _startHourlyNotifications();

    // Start threshold monitoring
    _startThresholdMonitoring();

    _isActive = true;
    notifyListeners();
  }

  /// Stop the notification scheduler
  void stop() {
    _notificationManager.stopHourlyNotifications();
    _thresholdCheckTimer?.cancel();
    _stopEmailNotifications();
    _isActive = false;
    notifyListeners();
  }

  /// Start hourly notifications for selected station
  Future<void> _startHourlyNotifications() async {
    final selectedStationId = _notificationService.selectedStationId;
    if (selectedStationId != null &&
        _notificationService.settings.hourlyUpdatesEnabled &&
        _notificationService.settings.emailNotificationsEnabled) {
      await _notificationManager.startHourlyNotifications(selectedStationId);
      _startEmailNotifications();
    } else if (selectedStationId != null &&
        _notificationService.settings.hourlyUpdatesEnabled) {
      await _notificationManager.startHourlyNotifications(selectedStationId);
    } else {
      debugPrint('Email scheduler not started: $selectedStationId, hourly=${_notificationService.settings.hourlyUpdatesEnabled}, email=${_notificationService.settings.emailNotificationsEnabled}');
      _stopEmailNotifications();
    }
  }

  /// Start monitoring water level thresholds
  void _startThresholdMonitoring() {
    _thresholdCheckTimer = Timer.periodic(const Duration(minutes: 5), (timer) async {
      await _checkThresholds();
    });
  }

  /// Check water level thresholds for all stations
  Future<void> _checkThresholds() async {
    final selectedStationId = _notificationService.selectedStationId;
    if (selectedStationId == null) {
      return;
    }

    final station = StationList.getStationById(selectedStationId);
    if (station == null) return;

    final prediction = await _riverPredictionApiClient.getStationPrediction(station.id);
    if (prediction == null) return;

    final nextHour = prediction.getPrediction('1h');
    if (nextHour == null) return;

    final criticalLevel = prediction.alertLevels['critical'];
    final alarmLevel = prediction.alertLevels['alarm'];
    final alertLevel = prediction.alertLevels['alert'];

    if (criticalLevel != null && nextHour >= criticalLevel) {
      await _notificationManager.sendCriticalNotification(station.id, nextHour);
      return;
    }

    if (alarmLevel != null && nextHour >= alarmLevel) {
      await _notificationManager.sendWarningNotification(station.id, nextHour);
      return;
    }

    if (alertLevel != null && nextHour >= alertLevel) {
      await _notificationManager.sendWarningNotification(station.id, nextHour);
    }
  }

  /// Check thresholds for a specific station
  Future<void> _checkStationThresholds(StationModel station, double waterLevel) async {
    final status = station.getStatus(waterLevel);

    switch (status) {
      case StationStatus.critical:
        if (_notificationService.settings.criticalAlertsEnabled) {
          await _notificationManager.sendCriticalNotification(station.id, waterLevel);
        }
        break;
      case StationStatus.warning:
        if (_notificationService.settings.warningAlertsEnabled) {
          await _notificationManager.sendWarningNotification(station.id, waterLevel);
        }
        break;
      case StationStatus.normal:
      case StationStatus.unknown:
        // No action needed for normal/unknown status
        break;
    }
  }

  /// Handle settings changes
  void _onSettingsChanged() {
    _updateNotificationSchedule();
  }

  /// Update notification schedule based on current settings
  Future<void> _updateNotificationSchedule() async {
    final selectedStationId = _notificationService.selectedStationId;

    _notificationManager.stopHourlyNotifications();
    _stopEmailNotifications();

    if (selectedStationId != null &&
        _notificationService.settings.hourlyUpdatesEnabled &&
        _notificationService.settings.emailNotificationsEnabled &&
        _notificationService.areNotificationsAllowed()) {
      await _notificationManager.startHourlyNotifications(selectedStationId);
      _startEmailNotifications();
    } else {
      debugPrint('Email scheduler inactive after schedule update.');
    }

    notifyListeners();
  }

  /// Manually trigger a test notification
  Future<void> sendTestNotification() async {
    final selectedStation = _notificationService.getSelectedStation();
    if (selectedStation == null) return;

    // Send a test hourly notification
    await _notificationManager.sendHourlyUpdateNotification(selectedStation.id);
  }

  /// Get current status of the scheduler
  bool get isActive => _isActive;

  /// Check if hourly notifications are running
  bool get isHourlyNotificationsActive {
    return _notificationService.selectedStationId != null &&
           _notificationService.settings.hourlyUpdatesEnabled;
  }

  /// Get mock water level (replace with actual API call)
  Future<double?> _getCurrentWaterLevel(String stationId) async {
    // This is a mock implementation
    // In real app, this would call your water level API
    await Future.delayed(const Duration(milliseconds: 300));

    // Simulate different water levels for different stations
    final baseLevel = 12.0;
    final variation = (DateTime.now().millisecondsSinceEpoch % 100) / 10.0;
    return baseLevel + variation;
  }

  Future<void> runBackgroundTick() async {
    final selectedStationId = _notificationService.selectedStationId;
    if (selectedStationId != null &&
        _notificationService.settings.hourlyUpdatesEnabled) {
      await _notificationManager.sendHourlyUpdateNotification(selectedStationId);
    }

    await _checkThresholds();
  }

  void _startEmailNotifications() {
    _stopEmailNotifications();

    _emailTimer = Timer.periodic(const Duration(hours: 1), (timer) async {
      final station = _notificationService.getSelectedStation();
      final recipientEmail = _authService.currentUser?.email;

      if (station == null || recipientEmail == null || recipientEmail.isEmpty) {
        debugPrint('Email scheduler stopping: missing station or user email.');
        timer.cancel();
        _emailTimer = null;
        return;
      }

      try {
        await _emailNotificationService.sendTestEmail(
          station: station,
          recipientEmail: recipientEmail,
        );
        debugPrint(
          'Email scheduler sent update for ${station.name} to $recipientEmail',
        );
      } catch (e, stackTrace) {
        debugPrint('Email scheduler failed: $e\n$stackTrace');
        debugPrint('Stopping email scheduler due to error.');
        timer.cancel();
        _emailTimer = null;
      }
    });

    debugPrint('Email scheduler active (interval: 1 hour).');
  }

  void _stopEmailNotifications() {
    if (_emailTimer != null) {
      debugPrint('Email scheduler stopped.');
    }
    _emailTimer?.cancel();
    _emailTimer = null;
  }

  /// Clean up resources
  @override
  void dispose() {
    _notificationService.removeListener(_onSettingsChanged);
    _thresholdCheckTimer?.cancel();
    _stopEmailNotifications();
    _notificationManager.dispose();
    super.dispose();
  }
}