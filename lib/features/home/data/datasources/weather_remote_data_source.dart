import 'package:http/http.dart' as http;
import '../models/weather_model.dart';

abstract class WeatherRemoteDataSource {
  Future<WeatherModel> getCurrentWeather();
}

class WeatherRemoteDataSourceImpl implements WeatherRemoteDataSource {
  final http.Client client;
  WeatherRemoteDataSourceImpl({required this.client});

  final String apiUrl =
      "https://api.open-meteo.com/v1/forecast?latitude=14.67&longitude=121.10&hourly=temperature_2m,precipitation,relative_humidity_2m,wind_speed_10m&forecast_days=1";

  @override
  Future<WeatherModel> getCurrentWeather() async {
    final response = await client.get(Uri.parse(apiUrl));

    if (response.statusCode == 200) {
      return WeatherModel.fromJson(response.body);
    } else {
      throw Exception('Failed to load weather data');
    }
  }
}