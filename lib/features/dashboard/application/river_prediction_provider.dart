import 'dart:async';
import 'package:flutter/material.dart';
import '../../../services/river_prediction_api_client.dart';

/// Provider for managing river level predictions
class RiverPredictionProvider with ChangeNotifier {
  final RiverPredictionApiClient _apiClient;

  RiverPredictionProvider({RiverPredictionApiClient? apiClient})
      : _apiClient = apiClient ?? RiverPredictionApiClient();

  // State management
  bool _isLoading = false;
  bool _isInitializing = false;
  String? _error;

  // Comprehensive prediction cache for all stations and models
  final Map<String, PredictionResponse> _predictionCache =
      {}; // Key: "modelType"
  List<Station> _stations = [];

  // Cache metadata
  DateTime? _lastUpdated;
  Timer? _refreshTimer;
  String _currentModelType = 'full';

  // Preloading progress tracking
  int _totalPreloadTasks = 0;
  int _completedPreloadTasks = 0;

  // Getters
  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;
  String? get error => _error;
  List<Station> get stations => List.unmodifiable(_stations);
  DateTime? get lastUpdated => _lastUpdated;
  String get currentModelType => _currentModelType;

  // Cache getters
  bool get hasAnyData => _predictionCache.isNotEmpty;
  double get preloadProgress => _totalPreloadTasks > 0
      ? _completedPreloadTasks / _totalPreloadTasks
      : 0.0;

  /// Get predictions for specific model type
  PredictionResponse? getPredictions(String modelType) {
    return _predictionCache[modelType];
  }

  /// Get cached predictions for current model
  PredictionResponse? get latestPredictions =>
      _predictionCache[_currentModelType];

  /// Initialize the provider with comprehensive preloading
  Future<void> initialize() async {
    _isInitializing = true;
    _error = null;
    notifyListeners();

    try {
      debugPrint('🚀 Starting comprehensive prediction preloading...');

      // Load stations first
      await loadStations();

      // Preload all predictions for all models
      await _preloadAllPredictions();

      debugPrint('✅ Prediction preloading completed successfully!');

      // Set up auto-refresh every hour
      _setupAutoRefresh();
    } catch (e) {
      _error = 'Failed to initialize predictions: $e';
      debugPrint('❌ Initialization error: $e');
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  /// Preload predictions for all model types
  Future<void> _preloadAllPredictions() async {
    final models = ['full', 'ablated'];
    _totalPreloadTasks = models.length;
    _completedPreloadTasks = 0;

    // Load predictions for each model concurrently
    final futures = models.map((modelType) => _loadModelPredictions(modelType));
    await Future.wait(futures);
  }

  /// Load predictions for a specific model type
  Future<void> _loadModelPredictions(String modelType, {int retryCount = 0}) async {
    try {
      debugPrint('📊 Loading predictions for model: $modelType');

      final response = await _apiClient.getPredictions(
        lookbackHours: 72,
        modelType: modelType,
      );

      _predictionCache[modelType] = response;
      _completedPreloadTasks++;

      debugPrint(
          '✅ Loaded ${response.predictions.length} station predictions for $modelType model');
      notifyListeners();
    } on TimeoutException catch (e) {
      debugPrint('⏱️ Timeout loading $modelType model: $e');
      if (retryCount < 2) {
        debugPrint('🔄 Retrying $modelType model... (attempt ${retryCount + 1}/2)');
        await Future.delayed(Duration(seconds: 3));
        return _loadModelPredictions(modelType, retryCount: retryCount + 1);
      }
      debugPrint('❌ Failed to load $modelType model after retries');
      rethrow;
    } catch (e) {
      debugPrint('❌ Error loading $modelType model predictions: $e');
      if (retryCount < 2) {
        debugPrint('🔄 Retrying $modelType model... (attempt ${retryCount + 1}/2)');
        await Future.delayed(Duration(seconds: 2));
        return _loadModelPredictions(modelType, retryCount: retryCount + 1);
      }
      rethrow;
    }
  }

  /// Set up automatic refresh timer
  void _setupAutoRefresh() {
    _refreshTimer = Timer.periodic(
      const Duration(hours: 1),
      (_) {
        debugPrint('🔄 Auto-refreshing all predictions...');
        _refreshAllPredictions();
      },
    );
  }

  /// Load available stations
  Future<void> loadStations() async {
    try {
      _stations = await _apiClient.getStations();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading stations: $e');
      // Don't set error for stations, just log it
    }
  }

  /// Switch to different model type (instant - uses cached data)
  void switchModel(String modelType) {
    if (modelType != _currentModelType) {
      _currentModelType = modelType;
      debugPrint('🔄 Switched to model: $modelType (instant from cache)');
      notifyListeners();
    }
  }

  /// Refresh all cached predictions
  Future<void> _refreshAllPredictions() async {
    if (_isLoading || _isInitializing) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _preloadAllPredictions();
      _lastUpdated = DateTime.now();
      debugPrint('🔄 Successfully refreshed all predictions');
    } catch (e) {
      _error = _formatError(e);
      debugPrint('❌ Error refreshing predictions: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Manual refresh trigger for UI
  Future<void> refreshPredictions() async {
    await _refreshAllPredictions();
  }

  /// Get prediction for a specific station from current model
  StationPrediction? getStationPrediction(String stationName) {
    return _predictionCache[_currentModelType]
        ?.getStationPrediction(stationName);
  }

  /// Get prediction for specific station and model type
  StationPrediction? getStationPredictionForModel(
      String stationName, String modelType) {
    return _predictionCache[modelType]?.getStationPrediction(stationName);
  }

  /// Get predictions for specific time horizon across all stations (current model)
  Map<String, double?> getPredictionsForHorizon(String horizon) {
    final predictions = _predictionCache[_currentModelType];
    if (predictions == null) return {};

    final result = <String, double?>{};
    for (final station in predictions.predictions) {
      result[station.station] = station.getPrediction(horizon);
    }
    return result;
  }

  /// Get stations currently in alert/alarm/critical status from current model
  List<StationPrediction> getStationsInAlert() {
    final predictions = _predictionCache[_currentModelType];
    if (predictions == null) return [];

    return predictions.predictions
        .where((station) => station.isInAlert)
        .toList();
  }

  /// Get the most critical station from current model
  StationPrediction? getMostCriticalStation() {
    final predictions = _predictionCache[_currentModelType];
    if (predictions == null) return null;

    StationPrediction? mostCritical;
    double highestLevel = 0.0;

    for (final station in predictions.predictions) {
      if (station.currentLevel != null &&
          station.currentLevel! > highestLevel) {
        highestLevel = station.currentLevel!;
        mostCritical = station;
      }
    }

    return mostCritical;
  }

  /// Get stations expected to reach alert levels in the future from current model
  List<String> getStationsWithFutureAlerts({String horizon = '24h'}) {
    final predictions = _predictionCache[_currentModelType];
    if (predictions == null) return [];

    final stationsWithAlerts = <String>[];

    for (final station in predictions.predictions) {
      final prediction = station.getPrediction(horizon);
      final alertLevel = station.getAlertLevel('alert');

      if (prediction != null &&
          alertLevel != null &&
          prediction >= alertLevel) {
        stationsWithAlerts.add(station.station);
      }
    }

    return stationsWithAlerts;
  }

  /// Test API connectivity
  Future<bool> testConnection() async {
    try {
      return await _apiClient.healthCheck();
    } catch (e) {
      return false;
    }
  }

  /// Compare predictions from both models using cached data
  Map<String, PredictionResponse?> compareModels() {
    return {
      'full': _predictionCache['full'],
      'ablated': _predictionCache['ablated'],
    };
  }

  /// Check if specific model has cached data
  bool hasModelData(String modelType) {
    return _predictionCache.containsKey(modelType);
  }

  /// Get all available model types with data
  List<String> getAvailableModels() {
    return _predictionCache.keys.toList();
  }

  /// Get model information
  Future<Map<String, dynamic>?> getModelInfo() async {
    try {
      return await _apiClient.getModelInfo();
    } catch (e) {
      debugPrint('Error getting model info: $e');
      return null;
    }
  }

  /// Refresh all data
  Future<void> refresh() async {
    await _refreshAllPredictions();
  }

  /// Clear error state
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Format error messages for user display
  String _formatError(dynamic error) {
    final errorStr = error.toString();

    if (errorStr.contains('SocketException') ||
        errorStr.contains('NetworkException')) {
      return 'Network connection error. Please check your internet connection.';
    }

    if (errorStr.contains('TimeoutException')) {
      return 'Request timed out. Please try again.';
    }

    if (errorStr.contains('FormatException')) {
      return 'Invalid data received from server.';
    }

    if (errorStr.contains('Failed to get predictions: 4')) {
      return 'Server error. Please try again later.';
    }

    if (errorStr.contains('Failed to get predictions: 5')) {
      return 'Server is temporarily unavailable.';
    }

    // Generic error
    return 'Unable to load predictions. Please try again.';
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _apiClient.dispose();
    super.dispose();
  }
}
