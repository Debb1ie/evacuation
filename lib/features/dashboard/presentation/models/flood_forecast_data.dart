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
  final String? modelType; // Add model type information
  final ModelDetails? modelDetails; // Model details
  final String? stationName; // Station name
  final PerformanceMetrics? performanceMetrics; // Performance metrics
  final Map<String, double>? allPredictions; // All time horizon predictions for progressive timeline

  const RiverForecast({
    required this.timeLabel,
    required this.riverLevel,
    required this.waterStatus,
    required this.statusColor,
    required this.chartIcon,
    required this.chartData,
    required this.highlights,
    required this.description,
    this.modelType,
    this.modelDetails,
    this.stationName,
    this.performanceMetrics,
    this.allPredictions,
  });

  /// Get display name for model type
  String get modelDisplayName {
    switch (modelType) {
      case 'full':
        return 'STGAE-GAT';
      case 'ablated':
        return 'GAT';
      default:
        return 'Unknown';
    }
  }
}

/// Static data provider for river water level forecasting
class FloodForecastData {
  /// Generate realistic forecast data for demonstration (using actual Marikina water level ranges)
  static List<RiverForecast> getDummyForecastData() {
    return [
      RiverForecast(
        timeLabel: 'Next 1 Hour',
        riverLevel: 15.8,
        waterStatus: 'Normal',
        statusColor: Colors.green,
        chartIcon: Icons.show_chart,
        chartData: [15.4, 15.6, 15.8, 15.7, 15.5],
        highlights: 'River level stable and within normal range',
        description:
            'Water levels are maintaining stable conditions with minor natural fluctuations. No concerns expected.',
      ),
      RiverForecast(
        timeLabel: 'Next 3 Hours',
        riverLevel: 16.4,
        waterStatus: 'Alert',
        statusColor: Colors.orange,
        chartIcon: Icons.trending_up,
        chartData: [15.8, 16.0, 16.2, 16.4, 16.3],
        highlights: 'Alert level - gradual increase in water levels expected',
        description:
            'Water levels showing upward trend due to upstream conditions. Continue monitoring for any changes.',
      ),
      RiverForecast(
        timeLabel: 'Next 6 Hours',
        riverLevel: 17.6,
        waterStatus: 'Alarm',
        statusColor: Colors.orange,
        chartIcon: Icons.bar_chart,
        chartData: [16.4, 16.8, 17.6, 17.4, 17.2],
        highlights: 'Alarm level - high water levels anticipated',
        description:
            'Water levels reaching alarm ranges. Increased monitoring recommended for safety.',
      ),
      RiverForecast(
        timeLabel: 'Next 12 Hours',
        riverLevel: 18.5,
        waterStatus: 'High',
        statusColor: Colors.red,
        chartIcon: Icons.bar_chart,
        chartData: [17.6, 18.0, 18.5, 18.3, 18.1],
        highlights: 'High water levels - approaching critical threshold',
        description:
            'Water levels approaching critical ranges. Emergency preparedness protocols may be activated.',
      ),
      RiverForecast(
        timeLabel: 'Next 24 Hours',
        riverLevel: 19.8,
        waterStatus: 'Critical',
        statusColor: Colors.red[900]!,
        chartIcon: Icons.trending_up,
        chartData: [18.5, 19.0, 19.8, 19.6, 19.4],
        highlights: 'Critical water levels forecast',
        description:
            'Water levels reaching critical thresholds. Emergency response teams on standby.',
      ),
      RiverForecast(
        timeLabel: 'Next 48 Hours',
        riverLevel: 20.2,
        waterStatus: 'Emergency',
        statusColor: Colors.red[900]!,
        chartIcon: Icons.bar_chart,
        chartData: [19.8, 20.0, 20.2, 20.1, 19.9],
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

/// Model details information
class ModelDetails {
  final String name;
  final String description;
  final String version;
  final List<String> components; // Model components

  const ModelDetails({
    required this.name,
    required this.description,
    required this.version,
    this.components = const [],
  });
}

/// Performance metrics for model predictions
class PerformanceMetrics {
  final double accuracy;
  final double rmse;
  final double mae;
  final double r2Score;
  final double nse; // Nash-Sutcliffe Efficiency
  final String horizon; // Forecast horizon (e.g., "1H", "3H", "6H")

  const PerformanceMetrics({
    required this.accuracy,
    required this.rmse,
    required this.mae,
    required this.r2Score,
    required this.nse,
    required this.horizon,
  });
}
