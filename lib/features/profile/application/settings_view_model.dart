import 'package:flutter/material.dart';

class SettingsViewModel extends ChangeNotifier {
  bool _emailAlerts = true;
  bool _smsAlerts = false;
  bool _pushNotifications = true;
  double _fontSize = 14.0;

  bool get emailAlerts => _emailAlerts;
  bool get smsAlerts => _smsAlerts;
  bool get pushNotifications => _pushNotifications;
  double get fontSize => _fontSize;

  void setEmailAlerts(bool value) {
    _emailAlerts = value;
    notifyListeners();
  }

  void setSmsAlerts(bool value) {
    _smsAlerts = value;
    notifyListeners();
  }

  void setPushNotifications(bool value) {
    _pushNotifications = value;
    notifyListeners();
  }

  void setFontSize(double value) {
    _fontSize = value;
    notifyListeners();
  }
}
