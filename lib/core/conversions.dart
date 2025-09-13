import 'package:marikina_flood_forecast/features/profile/application/settings_view_model.dart';

class UnitConverter {
  // --- TEMPERATURE ---
  static double convertTemperature(double valueCelsius, TemperatureUnit toUnit) {
    switch (toUnit) {
      case TemperatureUnit.celsius:
        return valueCelsius;
      case TemperatureUnit.fahrenheit:
        return (valueCelsius * 9 / 5) + 32;
    }
  }

  static String temperatureDisplay(double valueCelsius, TemperatureUnit toUnit) {
    final convertedValue = convertTemperature(valueCelsius, toUnit).toStringAsFixed(1);
    switch (toUnit) {
      case TemperatureUnit.celsius:
        return '$convertedValue°C';
      case TemperatureUnit.fahrenheit:
        return '$convertedValue°F';
    }
  }

  // --- WIND SPEED ---
  static double convertWindSpeed(double valueKmh, WindSpeedUnit toUnit) {
    switch (toUnit) {
      case WindSpeedUnit.kmh:
        return valueKmh;
      case WindSpeedUnit.ms:
        return valueKmh / 3.6;
      case WindSpeedUnit.knots:
        return valueKmh / 1.852;
    }
  }

  static String windSpeedDisplay(double valueKmh, WindSpeedUnit toUnit) {
    final convertedValue = convertWindSpeed(valueKmh, toUnit).toStringAsFixed(1);
    switch (toUnit) {
      case WindSpeedUnit.kmh:
        return '$convertedValue km/h';
      case WindSpeedUnit.ms:
        return '$convertedValue m/s';
      case WindSpeedUnit.knots:
        return '$convertedValue knots';
    }
  }
  
  // --- PRECIPITATION ---
  static double convertPrecipitation(double valueMm, PrecipitationUnit toUnit) {
    switch (toUnit) {
      case PrecipitationUnit.millimeters:
        return valueMm;
      case PrecipitationUnit.inches:
        return valueMm / 25.4;
    }
  }
  
  static String precipitationDisplay(double valueMm, PrecipitationUnit toUnit) {
    final convertedValue = convertPrecipitation(valueMm, toUnit).toStringAsFixed(2);
    switch (toUnit) {
      case PrecipitationUnit.millimeters:
        return '$convertedValue mm';
      case PrecipitationUnit.inches:
        return '$convertedValue in';
    }
  }

}