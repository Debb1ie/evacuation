import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// --- Enums for Unit Types ---

enum TemperatureUnit { celsius, fahrenheit }
enum WindSpeedUnit { kmh, ms, knots }
enum PressureUnit { hpa, inches, kpa, mm }
enum PrecipitationUnit { millimeters, inches }
enum DistanceUnit { kilometers, miles }

class SettingsViewModel extends ChangeNotifier {
  // --- Private properties with default values ---

  // Notification Settings
  bool _emailAlerts = true;
  bool _smsAlerts = false;
  bool _pushNotifications = true;

  // Measurement Units
  TemperatureUnit _temperatureUnit = TemperatureUnit.celsius;
  WindSpeedUnit _windSpeedUnit = WindSpeedUnit.kmh;
  PressureUnit _pressureUnit = PressureUnit.hpa;
  PrecipitationUnit _precipitationUnit = PrecipitationUnit.millimeters;
  DistanceUnit _distanceUnit = DistanceUnit.kilometers;

  // General Settings
  bool _timeFormat24h = true;
  bool _locationServicesEnabled = true;
  ThemeMode _themeMode = ThemeMode.system;

  // --- Public Getters ---

  // Notifications
  bool get emailAlerts => _emailAlerts;
  bool get smsAlerts => _smsAlerts;
  bool get pushNotifications => _pushNotifications;

  // Measurement Units
  TemperatureUnit get temperatureUnit => _temperatureUnit;
  WindSpeedUnit get windSpeedUnit => _windSpeedUnit;
  PressureUnit get pressureUnit => _pressureUnit;
  PrecipitationUnit get precipitationUnit => _precipitationUnit;
  DistanceUnit get distanceUnit => _distanceUnit;

  // General Settings
  bool get timeFormat24h => _timeFormat24h;
  bool get locationServicesEnabled => _locationServicesEnabled;
  ThemeMode get themeMode => _themeMode;

  // --- Constructor ---

  SettingsViewModel() {
    _loadSettings();
  }

  // --- Public Methods to Update Settings ---

  void setEmailAlerts(bool value) {
    _emailAlerts = value;
    _saveSettings();
    notifyListeners();
  }

  void setSmsAlerts(bool value) {
    _smsAlerts = value;
    _saveSettings();
    notifyListeners();
  }

  void setPushNotifications(bool value) {
    _pushNotifications = value;
    _saveSettings();
    notifyListeners();
  }

  void setTemperatureUnit(TemperatureUnit unit) {
    _temperatureUnit = unit;
    _saveSettings();
    notifyListeners();
  }

  void setWindSpeedUnit(WindSpeedUnit unit) {
    _windSpeedUnit = unit;
    _saveSettings();
    notifyListeners();
  }

  void setPressureUnit(PressureUnit unit) {
    _pressureUnit = unit;
    _saveSettings();
    notifyListeners();
  }

  void setPrecipitationUnit(PrecipitationUnit unit) {
    _precipitationUnit = unit;
    _saveSettings();
    notifyListeners();
  }

  void setDistanceUnit(DistanceUnit unit) {
    _distanceUnit = unit;
    _saveSettings();
    notifyListeners();
  }

  void setTimeFormat(bool is24h) {
    _timeFormat24h = is24h;
    _saveSettings();
    notifyListeners();
  }

  void setLocationServices(bool enabled) {
    _locationServicesEnabled = enabled;
    debugPrint('Location services set to: $enabled');
    _saveSettings();
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    _saveSettings();
    notifyListeners();
  }

  // --- Persistence with SharedPreferences ---

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('emailAlerts', _emailAlerts);
    await prefs.setBool('smsAlerts', _smsAlerts);
    await prefs.setBool('pushNotifications', _pushNotifications);
    await prefs.setString('temperatureUnit', _temperatureUnit.name);
    await prefs.setString('windSpeedUnit', _windSpeedUnit.name);
    await prefs.setString('pressureUnit', _pressureUnit.name);
    await prefs.setString('precipitationUnit', _precipitationUnit.name);
    await prefs.setString('distanceUnit', _distanceUnit.name);
    await prefs.setBool('timeFormat24h', _timeFormat24h);
    await prefs.setBool('locationServicesEnabled', _locationServicesEnabled);
    await prefs.setString('themeMode', _themeMode.name);
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    // Load Notification Settings
    _emailAlerts = prefs.getBool('emailAlerts') ?? _emailAlerts;
    _smsAlerts = prefs.getBool('smsAlerts') ?? _smsAlerts;
    _pushNotifications = prefs.getBool('pushNotifications') ?? _pushNotifications;

    // Load Measurement Units
    _temperatureUnit = TemperatureUnit.values.firstWhere(
        (e) => e.name == prefs.getString('temperatureUnit'),
        orElse: () => _temperatureUnit);
    _windSpeedUnit = WindSpeedUnit.values.firstWhere(
        (e) => e.name == prefs.getString('windSpeedUnit'),
        orElse: () => _windSpeedUnit);
    _pressureUnit = PressureUnit.values.firstWhere(
        (e) => e.name == prefs.getString('pressureUnit'),
        orElse: () => _pressureUnit);
    _precipitationUnit = PrecipitationUnit.values.firstWhere(
        (e) => e.name == prefs.getString('precipitationUnit'),
        orElse: () => _precipitationUnit);
    _distanceUnit = DistanceUnit.values.firstWhere(
        (e) => e.name == prefs.getString('distanceUnit'),
        orElse: () => _distanceUnit);

    // Load General Settings
    _timeFormat24h = prefs.getBool('timeFormat24h') ?? _timeFormat24h;
    _locationServicesEnabled =
        prefs.getBool('locationServicesEnabled') ?? _locationServicesEnabled;
    final savedThemeMode = prefs.getString('themeMode');
    if (savedThemeMode != null) {
      _themeMode = ThemeMode.values.firstWhere(
        (mode) => mode.name == savedThemeMode,
        orElse: () => _themeMode,
      );
    }
    
    notifyListeners();
  }
}
