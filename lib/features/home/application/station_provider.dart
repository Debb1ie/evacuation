import 'package:flutter/material.dart';
import 'package:marikina_flood_forecast/features/home/data/models/weather_model.dart';
import 'package:marikina_flood_forecast/features/home/domain/repositories/weather_repository.dart';
import 'package:marikina_flood_forecast/features/home/domain/entities/station_model.dart';

class StationProvider with ChangeNotifier {
  final WeatherRepository _weatherRepository;

  StationProvider(this._weatherRepository) {
    // Fetch data for the initial station when the provider is created
    fetchWeatherDataForSelectedStation();
  }

  // --- List of all available stations ---
  final List<Station> _stations = const [
    Station(name: 'NANGKA', latitude: 14.6740222, longitude: 121.1093194),
    Station(name: 'SAN MATEO', latitude: 14.6795472222222, longitude: 121.1097333333333),
    Station(name: 'STO NINO', latitude: 14.6359417, longitude: 121.0931222),
    Station(name: 'MONTALBAN', latitude: 14.7330833333333, longitude: 121.130580555556),
    Station(name: 'TUMANA', latitude: 14.6564277777778, longitude: 121.096508333333),
  ];
  
  List<Station> get stations => _stations;

  // --- State for the selected station ---
  late Station _selectedStation = _stations.first;
  Station get selectedStation => _selectedStation;

  int _weatherVersion = 0;
  int get weatherVersion => _weatherVersion;

  // --- State for the API call ---
  CurrentWeather? _weatherData;
  CurrentWeather? get weatherData => _weatherData;
  int? get weatherCode => _weatherData?.weatherCode;
  
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;


  // --- Actions ---
  void selectStation(Station newStation) {
    if (newStation != _selectedStation) {
      _selectedStation = newStation;
      fetchWeatherDataForSelectedStation(); // Fetch new data
    }
  }

  Future<void> fetchWeatherDataForSelectedStation() async {
    _isLoading = true;
    _errorMessage = null;
    _weatherVersion++;
    notifyListeners();

    try {
      final weather = await _weatherRepository.getCurrentWeather(
        latitude: _selectedStation.latitude,
        longitude: _selectedStation.longitude,
      );
      _weatherData = weather;
    } catch (e) {
      _errorMessage = "Failed to fetch weather data. Please try again.";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}