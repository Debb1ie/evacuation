import '../../data/models/weather_model.dart';

abstract class WeatherRepository {
  Future<CurrentWeather> getCurrentWeather({required double latitude, required double longitude});
}