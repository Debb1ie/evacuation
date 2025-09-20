import 'package:equatable/equatable.dart';

/// Represents a notification entity
class NotificationModel extends Equatable {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final NotificationPriority priority;
  final DateTime timestamp;
  final String stationId;
  final double? waterLevel;
  final bool isRead;
  final Map<String, dynamic>? additionalData;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.priority,
    required this.timestamp,
    required this.stationId,
    this.waterLevel,
    this.isRead = false,
    this.additionalData,
  });

  /// Create a copy of this notification with updated fields
  NotificationModel copyWith({
    String? id,
    String? title,
    String? message,
    NotificationType? type,
    NotificationPriority? priority,
    DateTime? timestamp,
    String? stationId,
    double? waterLevel,
    bool? isRead,
    Map<String, dynamic>? additionalData,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      priority: priority ?? this.priority,
      timestamp: timestamp ?? this.timestamp,
      stationId: stationId ?? this.stationId,
      waterLevel: waterLevel ?? this.waterLevel,
      isRead: isRead ?? this.isRead,
      additionalData: additionalData ?? this.additionalData,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        message,
        type,
        priority,
        timestamp,
        stationId,
        waterLevel,
        isRead,
        additionalData,
      ];
}

/// Types of notifications
enum NotificationType {
  hourlyUpdate('Hourly Water Level Update'),
  warningAlert('Warning Alert'),
  criticalAlert('Critical Alert'),
  stationChange('Station Change'),
  systemStatus('System Status');

  const NotificationType(this.displayName);
  final String displayName;
}

/// Priority levels for notifications
enum NotificationPriority {
  low('Low'),
  normal('Normal'),
  high('High'),
  critical('Critical');

  const NotificationPriority(this.displayName);
  final String displayName;
}

/// Notification settings for user preferences
class NotificationSettings extends Equatable {
  final bool hourlyUpdatesEnabled;
  final bool warningAlertsEnabled;
  final bool criticalAlertsEnabled;
  final bool systemNotificationsEnabled;
  final bool emailNotificationsEnabled;
  final bool pushNotificationsEnabled;
  final bool smsNotificationsEnabled;
  final String? selectedStationId;
  final DateTime? quietHoursStart;
  final DateTime? quietHoursEnd;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final String? selectedSoundUri;
  final String? selectedSoundTitle;

  const NotificationSettings({
    this.hourlyUpdatesEnabled = true,
    this.warningAlertsEnabled = true,
    this.criticalAlertsEnabled = true,
    this.systemNotificationsEnabled = true,
    this.emailNotificationsEnabled = false,
    this.pushNotificationsEnabled = true,
    this.smsNotificationsEnabled = false,
    this.selectedStationId,
    this.quietHoursStart,
    this.quietHoursEnd,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.selectedSoundUri,
    this.selectedSoundTitle,
  });

  /// Create a copy of settings with updated fields
  NotificationSettings copyWith({
    bool? hourlyUpdatesEnabled,
    bool? warningAlertsEnabled,
    bool? criticalAlertsEnabled,
    bool? systemNotificationsEnabled,
    bool? emailNotificationsEnabled,
    bool? pushNotificationsEnabled,
    bool? smsNotificationsEnabled,
    String? selectedStationId,
    DateTime? quietHoursStart,
    DateTime? quietHoursEnd,
    bool? soundEnabled,
    bool? vibrationEnabled,
    String? selectedSoundUri,
    String? selectedSoundTitle,
  }) {
    return NotificationSettings(
      hourlyUpdatesEnabled: hourlyUpdatesEnabled ?? this.hourlyUpdatesEnabled,
      warningAlertsEnabled: warningAlertsEnabled ?? this.warningAlertsEnabled,
      criticalAlertsEnabled: criticalAlertsEnabled ?? this.criticalAlertsEnabled,
      systemNotificationsEnabled: systemNotificationsEnabled ?? this.systemNotificationsEnabled,
      emailNotificationsEnabled: emailNotificationsEnabled ?? this.emailNotificationsEnabled,
      pushNotificationsEnabled: pushNotificationsEnabled ?? this.pushNotificationsEnabled,
      smsNotificationsEnabled: smsNotificationsEnabled ?? this.smsNotificationsEnabled,
      selectedStationId: selectedStationId ?? this.selectedStationId,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      selectedSoundUri: selectedSoundUri ?? this.selectedSoundUri,
      selectedSoundTitle: selectedSoundTitle ?? this.selectedSoundTitle,
    );
  }

  /// Check if notifications are allowed at the current time
  bool isNotificationAllowed(DateTime now) {
    if (quietHoursStart != null && quietHoursEnd != null) {
      int minutesSinceMidnight(DateTime dt) => dt.hour * 60 + dt.minute;

      final nowM = minutesSinceMidnight(now);
      final startM = minutesSinceMidnight(quietHoursStart!);
      final endM = minutesSinceMidnight(quietHoursEnd!);

      // Handle case where quiet hours span midnight
      if (startM <= endM) {
        if (nowM >= startM && nowM < endM) {
          return false;
        }
      } else {
        if (nowM >= startM || nowM < endM) {
          return false;
        }
      }
    }
    return true;
  }

  @override
  List<Object?> get props => [
        hourlyUpdatesEnabled,
        warningAlertsEnabled,
        criticalAlertsEnabled,
        systemNotificationsEnabled,
        emailNotificationsEnabled,
        pushNotificationsEnabled,
        smsNotificationsEnabled,
        selectedStationId,
        quietHoursStart,
        quietHoursEnd,
        soundEnabled,
        vibrationEnabled,
        selectedSoundUri,
        selectedSoundTitle,
      ];
}