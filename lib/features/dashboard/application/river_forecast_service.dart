import 'package:flutter/material.dart';
import '../presentation/models/flood_forecast_data.dart';
import '../../../services/river_prediction_api_client.dart';
import '../../home/domain/entities/station_model.dart' as StationModel;

/// Service to convert API data to UI-friendly RiverForecast objects
class RiverForecastService {
  static final RiverPredictionApiClient _apiClient = RiverPredictionApiClient();
  static Map<String, dynamic>? _cachedModelInfo;
  
  /// Fetch and cache model information
  static Future<Map<String, dynamic>?> _getModelInfo() async {
    if (_cachedModelInfo != null) {
      return _cachedModelInfo;
    }
    
    try {
      _cachedModelInfo = await _apiClient.getModelInfo();
      return _cachedModelInfo;
    } catch (e) {
      print('❌ Error fetching model info: $e');
      return null;
    }
  }
  
  /// Convert API station prediction to RiverForecast objects for UI
  static Future<List<RiverForecast>> convertToRiverForecasts({
    required StationPrediction stationPrediction,
    String? selectedStation,
    String? modelType,
    StationModel.Station?
        station, // Add Station parameter for correct thresholds
  }) async {
    final forecasts = <RiverForecast>[];
    final predictions = stationPrediction.predictions;
    
    // Fetch model info for details and metrics
    final modelInfo = await _getModelInfo();
    
    // Extract model details based on model type
    ModelDetails? modelDetails;
    
    if (modelInfo != null && modelType != null) {
      final models = modelInfo['models'] as Map<String, dynamic>?;
      final modelData = models?[modelType] as Map<String, dynamic>?;
      
      if (modelData != null) {
        // Extract model architecture details from the 'models' section
        modelDetails = ModelDetails(
          name: modelData['name']?.toString() ?? (modelType == 'full' ? 'STGAE-GAT' : 'GAT'),
          description: modelData['description']?.toString() ?? 'Graph Attention Network model for river level prediction',
          version: '1.0',
          components: (modelData['components'] as List<dynamic>?)
              ?.map((c) => c.toString())
              .toList() ?? [],
        );
      }
    }

    // Use local station thresholds instead of API alert levels
    final alertLevels = station != null
        ? {
            'alert': station.alertLevel,
            'alarm': station.alarmLevel,
            'critical': station.criticalLevel,
          }
        : stationPrediction
            .alertLevels; // Fallback to API levels if no station provided

    // Time horizons in order
    final horizons = ['1h', '3h', '6h', '12h', '24h', '48h'];
    final timeLabels = {
      '1h': 'Next 1 Hour',
      '3h': 'Next 3 Hours',
      '6h': 'Next 6 Hours',
      '12h': 'Next 12 Hours',
      '24h': 'Next 24 Hours',
      '48h': 'Next 48 Hours',
    };

    // Get performance metrics for this station
    Map<String, dynamic>? stationMetrics;
    if (modelInfo != null && modelType != null) {
      final perfMetrics = modelInfo['performance_metrics'] as Map<String, dynamic>?;
      final modelKey = modelType == 'full' ? 'full_model' : 'ablated_model';
      final modelMetrics = perfMetrics?[modelKey] as Map<String, dynamic>?;
      stationMetrics = modelMetrics?[stationPrediction.station] as Map<String, dynamic>?;
    }

    for (int i = 0; i < horizons.length; i++) {
      final horizon = horizons[i];
      final prediction = predictions[horizon];
      if (prediction == null) continue;

      final waterStatus = _getWaterStatus(prediction, alertLevels);
      final statusColor = _getStatusColor(waterStatus);
      final chartData = _generateChartData(prediction, horizon);
      
      // Create map of all predictions up to current horizon for progressive timeline
      final allPredictionsMap = <String, double>{};
      for (int j = 0; j <= i; j++) {
        final h = horizons[j];
        final pred = predictions[h];
        if (pred != null) {
          allPredictionsMap[h] = pred;
        }
      }
      
      // Create performance metrics specific to this horizon
      PerformanceMetrics? horizonMetrics;
      if (stationMetrics != null) {
        try {
          final horizonsList = stationMetrics['horizons'] as List<dynamic>?;
          final maeList = stationMetrics['mae'] as List<dynamic>?;
          final rmseList = stationMetrics['rmse'] as List<dynamic>?;
          final nseList = stationMetrics['nse'] as List<dynamic>?;
          
          // Find the index for this horizon in the horizons list
          final horizonIndex = horizonsList?.indexWhere((h) => h.toString() == horizon) ?? -1;
          
          if (horizonIndex >= 0 && maeList != null && rmseList != null && nseList != null) {
            horizonMetrics = PerformanceMetrics(
              accuracy: 0.0, // Not provided in API
              rmse: (rmseList[horizonIndex] as num?)?.toDouble() ?? 0.0,
              mae: (maeList[horizonIndex] as num?)?.toDouble() ?? 0.0,
              r2Score: 0.0, // Not provided in API
              nse: (nseList[horizonIndex] as num?)?.toDouble() ?? 0.0,
              horizon: horizon,
            );
          }
        } catch (e) {
          print('⚠️ Error extracting metrics for $horizon: $e');
        }
      }

      forecasts.add(RiverForecast(
        timeLabel: timeLabels[horizon] ?? horizon,
        riverLevel: prediction,
        waterStatus: waterStatus,
        statusColor: statusColor,
        chartIcon: _getChartIcon(waterStatus),
        chartData: chartData,
        highlights: _getHighlights(waterStatus, prediction),
        description:
            _getDescription(waterStatus, horizon, stationPrediction.station),
        modelType: modelType, // Include model type
        modelDetails: modelDetails, // Include model details
        stationName: stationPrediction.station, // Include station name
        performanceMetrics: horizonMetrics, // Include performance metrics
        allPredictions: allPredictionsMap, // Include all predictions up to this horizon
      ));
    }

    return forecasts;
  }

  /// Get water status based on prediction value and alert levels
  static String _getWaterStatus(
      double prediction, Map<String, double> alertLevels) {
    final criticalLevel = alertLevels['critical'];
    final alarmLevel = alertLevels['alarm'];
    final alertLevel = alertLevels['alert'];

    if (criticalLevel != null && prediction >= criticalLevel) {
      return 'Critical';
    } else if (alarmLevel != null && prediction >= alarmLevel) {
      return 'Alarm';
    } else if (alertLevel != null && prediction >= alertLevel) {
      return 'Alert';
    } else {
      return 'Normal';
    }
  }

  /// Get color based on water status
  static Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'critical':
        return Colors.red[900]!;
      case 'alarm':
        return Colors.red;
      case 'alert':
        return Colors.orange;
      case 'normal':
      default:
        return Colors.green;
    }
  }

  /// Get appropriate icon for status
  static IconData _getChartIcon(String status) {
    switch (status.toLowerCase()) {
      case 'critical':
        return Icons.trending_up;
      case 'alarm':
        return Icons.bar_chart;
      case 'alert':
        return Icons.trending_up;
      case 'normal':
      default:
        return Icons.show_chart;
    }
  }

  /// Generate chart data points for visualization
  static List<double> _generateChartData(double prediction, String horizon) {
    // Generate realistic chart progression towards the prediction
    final baseValue = prediction * 0.95;
    final variance = prediction * 0.05;

    return [
      baseValue,
      baseValue + variance * 0.3,
      baseValue + variance * 0.6,
      baseValue + variance * 0.8,
      prediction,
    ];
  }

  /// Get highlights text based on status
  static String _getHighlights(String status, double level) {
    switch (status.toLowerCase()) {
      case 'critical':
        return 'Critical water levels - Emergency protocols activated';
      case 'alarm':
        return 'Alarm level - High water levels anticipated';
      case 'alert':
        return 'Alert level - Elevated water conditions expected';
      case 'normal':
      default:
        return 'River level stable and within normal range';
    }
  }

  /// Get description based on status and time horizon
  static String _getDescription(String status, String horizon, String station) {
    final timeDescription = _getTimeDescription(horizon);

    switch (status.toLowerCase()) {
      case 'critical':
        return 'Critical water levels expected $timeDescription at $station station. Emergency response teams are on standby. Follow all evacuation orders immediately.';
      case 'alarm':
        return 'High water levels predicted $timeDescription at $station station. Emergency preparedness protocols may be activated. Stay alert for updates.';
      case 'alert':
        return 'Water levels showing upward trend $timeDescription at $station station. Continue monitoring for any changes and prepare for possible alerts.';
      case 'normal':
      default:
        return 'Water levels expected to remain stable $timeDescription at $station station with minor natural fluctuations. No concerns anticipated.';
    }
  }

  /// Convert horizon to readable time description
  static String _getTimeDescription(String horizon) {
    switch (horizon) {
      case '1h':
        return 'within the next hour';
      case '3h':
        return 'within the next 3 hours';
      case '6h':
        return 'within the next 6 hours';
      case '12h':
        return 'within the next 12 hours';
      case '24h':
        return 'within the next 24 hours';
      case '48h':
        return 'within the next 48 hours';
      default:
        return 'in the forecast period';
    }
  }

  /// Create comprehensive forecast summary for all stations
  static List<RiverForecast> createStationSummaryForecasts(
    List<StationPrediction> stationPredictions, {
    String? modelType, // Add model type parameter
  }) {
    final summaryForecasts = <RiverForecast>[];

    // Group by time horizons
    final horizons = ['1h', '3h', '6h', '12h', '24h', '48h'];

    for (final horizon in horizons) {
      double totalLevel = 0;
      int stationCount = 0;
      String overallStatus = 'Normal';
      Color statusColor = Colors.green;

      // Calculate average and determine overall status
      for (final station in stationPredictions) {
        final prediction = station.predictions[horizon];
        if (prediction != null) {
          totalLevel += prediction;
          stationCount++;

          final stationStatus =
              _getWaterStatus(prediction, station.alertLevels);
          if (_getStatusPriority(stationStatus) >
              _getStatusPriority(overallStatus)) {
            overallStatus = stationStatus;
            statusColor = _getStatusColor(stationStatus);
          }
        }
      }

      if (stationCount > 0) {
        final averageLevel = totalLevel / stationCount;

        summaryForecasts.add(RiverForecast(
          timeLabel: _getTimeLabel(horizon),
          riverLevel: averageLevel,
          waterStatus: overallStatus,
          statusColor: statusColor,
          chartIcon: _getChartIcon(overallStatus),
          chartData: _generateChartData(averageLevel, horizon),
          highlights: _getSummaryHighlights(overallStatus, stationCount),
          description:
              _getSummaryDescription(overallStatus, horizon, stationCount),
          modelType: modelType, // Include model type in summary
        ));
      }
    }

    return summaryForecasts;
  }

  /// Get time label for horizon
  static String _getTimeLabel(String horizon) {
    const labels = {
      '1h': 'Next 1 Hour',
      '3h': 'Next 3 Hours',
      '6h': 'Next 6 Hours',
      '12h': 'Next 12 Hours',
      '24h': 'Next 24 Hours',
      '48h': 'Next 48 Hours',
    };
    return labels[horizon] ?? horizon;
  }

  /// Get status priority for comparison
  static int _getStatusPriority(String status) {
    switch (status.toLowerCase()) {
      case 'critical':
        return 4;
      case 'alarm':
        return 3;
      case 'alert':
        return 2;
      case 'normal':
      default:
        return 1;
    }
  }

  /// Get summary highlights for multiple stations
  static String _getSummaryHighlights(String status, int stationCount) {
    switch (status.toLowerCase()) {
      case 'critical':
        return 'Critical conditions detected across monitoring stations';
      case 'alarm':
        return 'Alarm levels reached at one or more stations';
      case 'alert':
        return 'Alert conditions observed in the river system';
      case 'normal':
      default:
        return 'All $stationCount stations reporting normal conditions';
    }
  }

  /// Get summary description for multiple stations
  static String _getSummaryDescription(
      String status, String horizon, int stationCount) {
    final timeDesc = _getTimeDescription(horizon);

    switch (status.toLowerCase()) {
      case 'critical':
        return 'Critical water levels detected across the monitoring network $timeDesc. Emergency protocols are in effect. Follow all official evacuation orders and safety instructions.';
      case 'alarm':
        return 'High water levels detected at one or more stations $timeDesc. Emergency preparedness measures are being activated. Stay informed through official channels.';
      case 'alert':
        return 'Elevated water conditions observed in the river system $timeDesc. Increased monitoring is in place. Be prepared for potential status changes.';
      case 'normal':
      default:
        return 'All $stationCount monitoring stations indicate stable water levels $timeDesc. Normal river conditions are expected to continue.';
    }
  }
}
