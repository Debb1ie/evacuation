import 'package:flutter/material.dart';

/// Data model for river water level forecast predictions
class RiverForecast {
  final String timeLabel;
  final double riverLevel;
  final String waterStatus;
  final Color statusColor;
  final IconData chartIcon;
  final List<double> chartData;
  final String highlights;
  final String description;

  const RiverForecast({
    required this.timeLabel,
    required this.riverLevel,
    required this.waterStatus,
    required this.statusColor,
    required this.chartIcon,
    required this.chartData,
    required this.highlights,
    required this.description,
  });
}

/// Static data provider for river water level forecasting
class FloodForecastData {
  /// Generate dummy forecast data for demonstration
  static List<RiverForecast> getDummyForecastData() {
    return [
      RiverForecast(
        timeLabel: 'Next 1 Hour',
        riverLevel: 5.2,
        waterStatus: 'Normal',
        statusColor: Colors.green,
        chartIcon: Icons.show_chart,
        chartData: [4.8, 5.0, 5.2, 5.1, 4.9],
        highlights: 'River level stable and within normal range',
        description:
            'Water levels are maintaining stable conditions with minor natural fluctuations. No concerns expected.',
      ),
      RiverForecast(
        timeLabel: 'Next 3 Hours',
        riverLevel: 5.8,
        waterStatus: 'Elevated',
        statusColor: Colors.orange,
        chartIcon: Icons.trending_up,
        chartData: [5.2, 5.4, 5.6, 5.8, 5.7],
        highlights: 'Gradual increase in water levels expected',
        description:
            'Water levels showing upward trend due to upstream conditions. Continue monitoring for any changes.',
      ),
      RiverForecast(
        timeLabel: 'Next 6 Hours',
        riverLevel: 6.0,
        waterStatus: 'High',
        statusColor: Colors.red,
        chartIcon: Icons.bar_chart,
        chartData: [5.8, 5.9, 6.0, 5.9, 5.8],
        highlights: 'High water levels anticipated',
        description:
            'Water levels reaching elevated ranges. Increased monitoring recommended for safety.',
      ),
      RiverForecast(
        timeLabel: 'Next 12 Hours',
        riverLevel: 6.5,
        waterStatus: 'Very High',
        statusColor: Colors.red,
        chartIcon: Icons.bar_chart,
        chartData: [6.0, 6.2, 6.5, 6.4, 6.3],
        highlights: 'Very high water levels expected',
        description:
            'Water levels approaching critical ranges. Emergency preparedness protocols may be activated.',
      ),
      RiverForecast(
        timeLabel: 'Next 24 Hours',
        riverLevel: 7.0,
        waterStatus: 'Critical',
        statusColor: Colors.red[900]!,
        chartIcon: Icons.trending_up,
        chartData: [6.5, 6.8, 7.0, 6.9, 6.7],
        highlights: 'Critical water levels forecast',
        description:
            'Water levels reaching critical thresholds. Emergency response teams on standby.',
      ),
      RiverForecast(
        timeLabel: 'Next 48 Hours',
        riverLevel: 7.5,
        waterStatus: 'Emergency',
        statusColor: Colors.red[900]!,
        chartIcon: Icons.bar_chart,
        chartData: [7.0, 7.2, 7.5, 7.3, 7.1],
        highlights: 'Emergency level water conditions',
        description:
            'Extended high water levels expected. Follow all emergency protocols and evacuation orders.',
      ),
    ];
  }

  /// Get status color based on water level
  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'normal':
        return Colors.green;
      case 'elevated':
        return Colors.orange;
      case 'high':
        return Colors.red;
      case 'very high':
        return Colors.red;
      case 'critical':
        return Colors.red[900]!;
      case 'emergency':
        return Colors.red[900]!;
      default:
        return Colors.grey;
    }
  }

  /// Get appropriate icon based on water status
  static IconData getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'normal':
        return Icons.check_circle;
      case 'elevated':
        return Icons.info;
      case 'high':
        return Icons.warning;
      case 'very high':
        return Icons.error;
      case 'critical':
        return Icons.dangerous;
      case 'emergency':
        return Icons.emergency;
      default:
        return Icons.water;
    }
  }
}
