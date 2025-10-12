import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;

/// Data model for prediction request
class PredictionRequest {
  final int? lookbackHours;
  final String? modelType;

  const PredictionRequest({
    this.lookbackHours = 72,
    this.modelType = 'full',
  });

  Map<String, dynamic> toJson() => {
        'lookback_hours': lookbackHours,
        'model_type': modelType,
      };
}

/// Data model for station prediction
class StationPrediction {
  final String station;
  final double? currentLevel;
  final Map<String, double> predictions;
  final Map<String, double> alertLevels;

  const StationPrediction({
    required this.station,
    this.currentLevel,
    required this.predictions,
    required this.alertLevels,
  });

  factory StationPrediction.fromJson(Map<String, dynamic> json) {
    return StationPrediction(
      station: json['station'] as String,
      currentLevel: json['current_level']?.toDouble(),
      predictions: Map<String, double>.from(
        (json['predictions'] as Map<String, dynamic>)
            .map((key, value) => MapEntry(key, value.toDouble())),
      ),
      alertLevels: Map<String, double>.from(
        (json['alert_levels'] as Map<String, dynamic>)
            .map((key, value) => MapEntry(key, value.toDouble())),
      ),
    );
  }

  /// Get prediction for specific time horizon
  double? getPrediction(String horizon) => predictions[horizon];

  /// Get alert level threshold
  double? getAlertLevel(String level) => alertLevels[level];

  /// Check if station is currently in alert
  bool get isInAlert {
    if (currentLevel == null) return false;
    final alertThreshold = alertLevels['alert'];
    return alertThreshold != null && currentLevel! >= alertThreshold;
  }

  /// Check if station is currently in alarm
  bool get isInAlarm {
    if (currentLevel == null) return false;
    final alarmThreshold = alertLevels['alarm'];
    return alarmThreshold != null && currentLevel! >= alarmThreshold;
  }

  /// Check if station is currently in critical
  bool get isInCritical {
    if (currentLevel == null) return false;
    final criticalThreshold = alertLevels['critical'];
    return criticalThreshold != null && currentLevel! >= criticalThreshold;
  }

  /// Get current alert status
  String getCurrentStatus() {
    if (currentLevel == null) return 'Unknown';
    if (isInCritical) return 'Critical';
    if (isInAlarm) return 'Alarm';
    if (isInAlert) return 'Alert';
    return 'Normal';
  }
}

/// Data model for prediction response
class PredictionResponse {
  final DateTime timestamp;
  final String modelType;
  final Map<String, String> dataRange;
  final List<StationPrediction> predictions;

  const PredictionResponse({
    required this.timestamp,
    required this.modelType,
    required this.dataRange,
    required this.predictions,
  });

  factory PredictionResponse.fromJson(Map<String, dynamic> json) {
    return PredictionResponse(
      timestamp: DateTime.parse(json['timestamp'] as String),
      modelType: json['model_type'] as String,
      dataRange: Map<String, String>.from(json['data_range'] as Map),
      predictions: (json['predictions'] as List)
          .map((p) => StationPrediction.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Get prediction for specific station
  StationPrediction? getStationPrediction(String stationName) {
    try {
      return predictions.firstWhere(
        (p) => p.station.toUpperCase() == stationName.toUpperCase(),
      );
    } catch (e) {
      return null;
    }
  }
}

/// Data model for station information
class Station {
  final String name;
  final double lat;
  final double lon;
  final String obscd;

  const Station({
    required this.name,
    required this.lat,
    required this.lon,
    required this.obscd,
  });

  factory Station.fromJson(Map<String, dynamic> json) {
    final coordinates = json['coordinates'] as Map<String, dynamic>;
    return Station(
      name: json['name'] as String,
      lat: coordinates['lat'].toDouble(),
      lon: coordinates['lon'].toDouble(),
      obscd: json['obscd'] as String,
    );
  }
}

/// Client for the River Level Prediction API
class RiverPredictionApiClient {
  final Uri baseUrl;
  final http.Client _client;
  final bool _ownsClient;

  RiverPredictionApiClient({
    String baseUrl = 'https://river-level-api.onrender.com',
    http.Client? client,
  })  : baseUrl = Uri.parse(baseUrl),
        _client = client ?? http.Client(),
        _ownsClient = client == null;

  /// Test API connectivity
  Future<bool> healthCheck() async {
    try {
      final response = await _client.get(baseUrl);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Get list of available stations
  Future<List<Station>> getStations() async {
    final uri = baseUrl.resolve('/stations');

    try {
      final response = await _client.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to fetch stations: ${response.statusCode}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final stationsData = data['stations'] as List;

      return stationsData
          .map((s) => Station.fromJson(s as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Error fetching stations: $e');
    }
  }

  /// Get water level predictions for all stations
  Future<PredictionResponse> getPredictions({
    int lookbackHours = 72,
    String modelType = 'full',
  }) async {
    final uri = baseUrl.resolve('/predict');
    final request = PredictionRequest(
      lookbackHours: lookbackHours,
      modelType: modelType,
    );

    try {
      print('📡 RiverPredictionAPI: Requesting predictions from $uri');
      print('📡 RiverPredictionAPI: Model type: $modelType, Lookback: $lookbackHours hours');
      
      final response = await _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(request.toJson()),
      ).timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          print('⏱️ RiverPredictionAPI: Request timed out after 60 seconds');
          throw TimeoutException('Prediction request timed out after 60 seconds');
        },
      );

      print('📡 RiverPredictionAPI: Response status: ${response.statusCode}');

      if (response.statusCode != 200) {
        print('❌ RiverPredictionAPI: Error ${response.statusCode}: ${response.body}');
        throw Exception(
            'Failed to get predictions: ${response.statusCode} - ${response.body}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      print('✅ RiverPredictionAPI: Successfully received predictions');
      return PredictionResponse.fromJson(data);
    } catch (e) {
      print('❌ RiverPredictionAPI: Error getting predictions: $e');
      throw Exception('Error getting predictions: $e');
    }
  }

  /// Get predictions for a specific station
  Future<StationPrediction?> getStationPrediction(
    String stationName, {
    int lookbackHours = 72,
    String modelType = 'full',
  }) async {
    final response = await getPredictions(
      lookbackHours: lookbackHours,
      modelType: modelType,
    );

    return response.getStationPrediction(stationName);
  }

  /// Compare predictions from both models (full vs ablated)
  Future<Map<String, PredictionResponse>> compareModels({
    int lookbackHours = 72,
  }) async {
    final uri = baseUrl.resolve('/compare_models');
    final request = PredictionRequest(lookbackHours: lookbackHours);

    try {
      final response = await _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(request.toJson()),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to compare models: ${response.statusCode}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'full':
            PredictionResponse.fromJson(data['full'] as Map<String, dynamic>),
        'ablated': PredictionResponse.fromJson(
            data['ablated'] as Map<String, dynamic>),
      };
    } catch (e) {
      throw Exception('Error comparing models: $e');
    }
  }

  /// Get model information
  Future<Map<String, dynamic>> getModelInfo() async {
    final uri = baseUrl.resolve('/model_info');

    try {
      final response = await _client.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to get model info: ${response.statusCode}');
      }

      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Error getting model info: $e');
    }
  }

  /// Cleanup resources
  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
