import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart' as permission_handler;

/// Service for handling notification permissions
class NotificationPermissionsService extends ChangeNotifier {
  bool _notificationsPermission = false;
  bool _locationPermission = false;
  bool _isLoading = false;

  bool get notificationsPermission => _notificationsPermission;
  bool get locationPermission => _locationPermission;
  bool get isLoading => _isLoading;

  /// Check current notification permissions
  Future<void> checkPermissions() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Check notification permission
      final notificationStatus = await permission_handler.Permission.notification.status;
      _notificationsPermission = notificationStatus.isGranted;

      // Check location permission (needed for location-based alerts)
      final locationStatus = await permission_handler.Permission.location.status;
      _locationPermission = locationStatus.isGranted;

    } catch (e) {
      debugPrint('Error checking permissions: $e');
      _notificationsPermission = false;
      _locationPermission = false;
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Request notification permission
  Future<bool> requestNotificationPermission() async {
    _isLoading = true;
    notifyListeners();

    try {
      final status = await permission_handler.Permission.notification.request();
      _notificationsPermission = status.isGranted;

      if (!status.isGranted) {
        // Show rationale if permission is denied
        await _showPermissionRationale(
          'Notification Permission Required',
          'HydroCast needs notification permission to send you important flood alerts and water level updates.',
        );
      }
    } catch (e) {
      debugPrint('Error requesting notification permission: $e');
      _notificationsPermission = false;
    }

    _isLoading = false;
    notifyListeners();
    return _notificationsPermission;
  }

  /// Request location permission
  Future<bool> requestLocationPermission() async {
    _isLoading = true;
    notifyListeners();

    try {
      final status = await permission_handler.Permission.location.request();
      _locationPermission = status.isGranted;

      if (!status.isGranted) {
        // Show rationale if permission is denied
        await _showPermissionRationale(
          'Location Permission Required',
          'HydroCast needs location permission to provide location-based flood alerts and evacuation information.',
        );
      }
    } catch (e) {
      debugPrint('Error requesting location permission: $e');
      _locationPermission = false;
    }

    _isLoading = false;
    notifyListeners();
    return _locationPermission;
  }

  /// Request all required permissions
  Future<Map<String, bool>> requestAllPermissions() async {
    final results = <String, bool>{};

    results['notifications'] = await requestNotificationPermission();
    results['location'] = await requestLocationPermission();

    return results;
  }

  /// Open app settings
  Future<void> openAppSettings() async {
    await permission_handler.openAppSettings();
  }

  /// Show permission rationale dialog
  Future<void> _showPermissionRationale(String title, String message) async {
    // This would typically be called from a BuildContext
    // For now, we'll just log it
    debugPrint('$title: $message');
  }

  /// Check if all required permissions are granted
  bool get hasAllPermissions => _notificationsPermission && _locationPermission;

  /// Check if specific permission is granted
  bool hasPermission(PermissionType type) {
    switch (type) {
      case PermissionType.notifications:
        return _notificationsPermission;
      case PermissionType.location:
        return _locationPermission;
    }
  }

  /// Get permission status message
  String getPermissionStatusMessage() {
    if (hasAllPermissions) {
      return 'All permissions granted';
    }

    final missing = <String>[];
    if (!_notificationsPermission) missing.add('Notifications');
    if (!_locationPermission) missing.add('Location');

    return 'Missing permissions: ${missing.join(', ')}';
  }
}

/// Types of permissions
enum PermissionType {
  notifications('Notifications'),
  location('Location');

  const PermissionType(this.displayName);
  final String displayName;
}