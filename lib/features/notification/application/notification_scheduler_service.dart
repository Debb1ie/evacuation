import 'dart:async';
import 'package:flutter/material.dart';
import 'notification_manager.dart';
import 'notification_service.dart';
import '../domain/notification_model.dart';

/// Service for scheduling and coordinating notifications
class NotificationSchedulerService extends ChangeNotifier {
  final NotificationService _notificationService;
  final NotificationManager _notificationManager;

  StreamSubscription? _settingsSubscription;
  Timer? _thresholdCheckTimer;
  bool _isActive = false;

  NotificationSchedulerService({
    required NotificationService notificationService,
    required NotificationManager notificationManager,
  })  : _notificationService = notificationService,
      _notificationManager = notificationManager;

  /// Initialize the scheduler service
  Future<void> initialize() async {
    await _notificationManager.initialize();

    // Listen to settings changes
    _settingsSubscription = _notificationService.addListener(_onSettingsChanged);

    // Load initial settings
    await _notificationService.loadSettings();

    notifyListeners();
  }

  /// Start the notification scheduler
  Future<void> start() async {
    if (_isActive) return;

    await _notificationManager.initialize();

    // Start hourly notifications if enabled
    await _startHourlyNotifications();

    // Start threshold monitoring
    _startThresholdMonitoring();

    _isActive = true;
    notifyListeners();
  }

  /// Stop the notification scheduler
  void stop() {
    _notificationManager.stopHourlyNotifications();
    _thresholdCheckTimer?.cancel();
    _isActive = false;
    notifyListeners();
  }

  /// Start hourly notifications for selected station
  Future<void> _startHourlyNotifications() async {
    final selectedStationId = _notificationService.selectedStationId;
    if (selectedStationId != null && _notificationService.settings.hourlyUpdatesEnabled) {
      await _notificationManager.startHourlyNotifications(selectedStationId);
    }
  }

  /// Start monitoring water level thresholds
  void _startThresholdMonitoring() {
    // Check thresholds every 5 minutes
    _thresholdCheckTimer = Timer.periodic(const Duration(minutes: 5), (timer) async {
      await _checkThresholds();
    });
  }

  /// Check water level thresholds for all stations
  Future<void> _checkThresholds() async {
    if (!_notificationService.settings.warningAlertsEnabled &&
        !_notificationService.settings.criticalAlertsEnabled) {
      return;
    }

    // This would normally fetch real water level data
    // For now, we'll simulate threshold checking
    final stations = StationList.getActiveStations();

    for (final station in stations) {
      final waterLevel = await _getCurrentWaterLevel(station.id);
      if (waterLevel != null) {
        await _checkStationThresholds(station, waterLevel);
      }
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

    // Stop existing notifications
    _notificationManager.stopHourlyNotifications();

    // Start new notifications if conditions are met
    if (selectedStationId != null &&
        _notificationService.settings.hourlyUpdatesEnabled &&
        _notificationService.areNotificationsAllowed()) {
      await _notificationManager.startHourlyNotifications(selectedStationId);
    }

    notifyListeners();
  }

  /// Manually trigger a test notification
  Future<void> sendTestNotification() async {
    final selectedStation = _notificationService.getSelectedStation();
    if (selectedStation == null) return;

    // Send a test hourly notification
    await _notificationManager._sendHourlyUpdateNotification(selectedStation.id);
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

  /// Clean up resources
  void dispose() {
    _settingsSubscription?.cancel();
    _thresholdCheckTimer?.cancel();
    _notificationManager.dispose();
    super.dispose();
  }
}