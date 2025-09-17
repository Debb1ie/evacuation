import '../../data/models/weather_model.dart';
import '../entities/forecast.dart';

abstract class WeatherRepository {
  Future<CurrentWeather> getCurrentWeather({required double latitude, required double longitude});
  Future<Forecast> getForecast({
    required double latitude,
    required double longitude,
    int days = 7,
  });
}