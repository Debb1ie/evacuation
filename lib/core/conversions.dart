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

  // --- DEW POINT (using same logic as temperature) ---
  static String dewPointDisplay(double dewPointCelsius, TemperatureUnit toUnit) {
    return temperatureDisplay(dewPointCelsius, toUnit);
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

  // --- WIND DIRECTION ---
  static String windDirectionDisplay(double degrees) {
    const directions = [
      'N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE',
      'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW'
    ];
    final index = ((degrees + 11.25) / 22.5).floor() % 16;
    return '${directions[index]} (${degrees.round()}°)';
  }

  // --- CLOUD COVER ---
  static String cloudCoverDisplay(double percentage) {
    return '${percentage.round()}%';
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

  // --- PRESSURE ---
  static double convertPressure(double valueHpa, PressureUnit toUnit) {
    switch (toUnit) {
      case PressureUnit.hpa:
        return valueHpa;
      case PressureUnit.inches:
        return valueHpa * 0.0295299830714;
      case PressureUnit.kpa:
        return valueHpa / 10.0;
      case PressureUnit.mm:
        return valueHpa * 0.750061683;
    }
  }

  static String pressureDisplay(double valueHpa, PressureUnit toUnit) {
    final convertedValue = convertPressure(valueHpa, toUnit);
    switch (toUnit) {
      case PressureUnit.hpa:
        return '${convertedValue.toStringAsFixed(1)} hPa';
      case PressureUnit.inches:
        return '${convertedValue.toStringAsFixed(2)} inHg';
      case PressureUnit.kpa:
        return '${convertedValue.toStringAsFixed(2)} kPa';
      case PressureUnit.mm:
        return '${convertedValue.toStringAsFixed(1)} mmHg';
    }
  }
}