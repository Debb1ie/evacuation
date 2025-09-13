import 'package:flutter/material.dart';

/// Utility class for mapping Open-Meteo weather codes to
/// human readable descriptions and Material icons.
class WeatherCodeUtils {
  static const _defaultDescription = 'Unknown';
  static const _defaultIcon = Icons.help_outline;
  static const _defaultColor = Colors.black;

  static const Map<int, String> _descriptions = {
    0: 'Clear Sky',
    1: 'Mainly Clear',
    2: 'Partly Cloudy',
    3: 'Overcast',
    45: 'Fog',
    48: 'Depositing\nRime Fog',
    51: 'Light Drizzle',
    53: 'Moderate\nDrizzle',
    55: 'Dense Drizzle',
    56: 'Freezing\nDrizzle',
    57: 'Freezing\nDrizzle',
    61: 'Slight Rain',
    63: 'Moderate Rain',
    65: 'Heavy Rain',
    66: 'Freezing Rain',
    67: 'Heavy\nFreezing Rain',
    71: 'Slight Snowfall',
    73: 'Moderate\nSnowfall',
    75: 'Heavy Snowfall',
    77: 'Snow Grains',
    80: 'Rain Showers',
    81: 'Heavy Rain\nShowers',
    82: 'Violent Rain\nShowers',
    85: 'Snow Showers',
    86: 'Heavy Snow\nShowers',
    95: 'Thunderstorm',
    96: 'Thunderstorm\nwith Hail',
    99: 'Thunderstorm\nwith Heavy Hail',
  };

  static const Map<int, IconData> _icons = {
    0: Icons.wb_sunny,
    1: Icons.wb_sunny_outlined,
    2: Icons.cloud_queue,
    3: Icons.cloud,
    45: Icons.cloud,
    48: Icons.cloud,
    51: Icons.grain,
    53: Icons.grain,
    55: Icons.grain,
    56: Icons.ac_unit,
    57: Icons.ac_unit,
    61: Icons.beach_access,
    63: Icons.beach_access,
    65: Icons.grain,
    66: Icons.ac_unit,
    67: Icons.ac_unit,
    71: Icons.ac_unit,
    73: Icons.ac_unit,
    75: Icons.ac_unit,
    77: Icons.ac_unit,
    80: Icons.grain,
    81: Icons.grain,
    82: Icons.grain,
    85: Icons.ac_unit,
    86: Icons.ac_unit,
    95: Icons.thunderstorm,
    96: Icons.thunderstorm,
    99: Icons.thunderstorm,
  };

  /// Returns a description for a given [code].
  static String description(int? code) =>
      _descriptions[code] ?? _defaultDescription;

  /// Returns an icon for a given [code].
  static IconData icon(int? code) => _icons[code] ?? _defaultIcon;

  /// Returns a color for a given [code].
  static Color color(int? code) {
    switch (code) {
      case 0:
      case 1:
        return Colors.orange;
      case 2:
      case 3:
        return Colors.grey;
      case 45:
      case 48:
        return Colors.blueGrey;
      case 51:
      case 53:
      case 55:
      case 61:
      case 63:
      case 65:
      case 80:
      case 81:
      case 82:
        return Colors.blue;
      case 56:
      case 57:
      case 66:
      case 67:
      case 71:
      case 73:
      case 75:
      case 77:
      case 85:
      case 86:
        return Colors.lightBlueAccent;
      case 95:
      case 96:
      case 99:
        return Colors.deepPurple;
      default:
        return _defaultColor;
    }
  }
}
