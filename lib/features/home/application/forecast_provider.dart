import 'package:flutter/material.dart';
import 'package:marikina_flood_forecast/features/home/domain/entities/forecast.dart';
import 'package:marikina_flood_forecast/features/home/domain/repositories/weather_repository.dart';

class ForecastProvider with ChangeNotifier {
  final WeatherRepository _weatherRepository;
  final Map<String, Forecast> _forecastCache = {};
  final Map<String, bool> _loading = {};
  final Map<String, String?> _errors = {};
  final Map<String, DateTime> _lastUpdated = {};

  ForecastProvider(this._weatherRepository);

  Forecast? getForecast({
    required double latitude,
    required double longitude,
    int days = 7,
  }) {
    return _forecastCache[_cacheKey(latitude, longitude, days)];
  }

  List<ForecastPeriod> getForecastPeriods({
    required double latitude,
    required double longitude,
    int days = 7,
  }) {
    return _forecastCache[_cacheKey(latitude, longitude, days)]?.periods ?? [];
  }

  bool isLoading({
    required double latitude,
    required double longitude,
    int days = 7,
  }) {
    return _loading[_cacheKey(latitude, longitude, days)] ?? false;
  }

  String? errorMessage({
    required double latitude,
    required double longitude,
    int days = 7,
  }) {
    return _errors[_cacheKey(latitude, longitude, days)];
  }

  DateTime? lastUpdated({
    required double latitude,
    required double longitude,
    int days = 7,
  }) {
    return _lastUpdated[_cacheKey(latitude, longitude, days)];
  }

  Future<void> fetchForecast({
    required double latitude,
    required double longitude,
    int days = 7,
    bool forceRefresh = false,
  }) async {
    final key = _cacheKey(latitude, longitude, days);

    if (!forceRefresh && _forecastCache.containsKey(key)) {
      return;
    }

    _loading[key] = true;
    _errors[key] = null;
    notifyListeners();

    try {
      final forecast = await _weatherRepository.getForecast(
        latitude: latitude,
        longitude: longitude,
        days: days,
      );
      _forecastCache[key] = forecast;
      _lastUpdated[key] = DateTime.now();
    } catch (e) {
      _errors[key] = 'Failed to fetch forecast data. Please try again.';
    } finally {
      _loading[key] = false;
      notifyListeners();
    }
  }

  void clearCache({double? latitude, double? longitude, int days = 7}) {
    if (latitude != null && longitude != null) {
      final key = _cacheKey(latitude, longitude, days);
      _forecastCache.remove(key);
      _lastUpdated.remove(key);
      _errors.remove(key);
      _loading.remove(key);
    } else {
      _forecastCache.clear();
      _lastUpdated.clear();
      _errors.clear();
      _loading.clear();
    }
    notifyListeners();
  }

  String _cacheKey(double latitude, double longitude, int days) {
    final lat = latitude.toStringAsFixed(4);
    final lon = longitude.toStringAsFixed(4);
    return '$lat,$lon-$days';
  }
}