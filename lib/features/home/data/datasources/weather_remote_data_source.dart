import 'package:http/http.dart' as http;

import '../models/forecast_model.dart';
import '../models/weather_model.dart';

abstract class WeatherRemoteDataSource {
  Future<WeatherModel> getCurrentWeather({required double latitude, required double longitude});
  Future<ForecastModel> getForecast({
    required double latitude,
    required double longitude,
    int days = 7,
  });
}

class WeatherRemoteDataSourceImpl implements WeatherRemoteDataSource {
  final http.Client client;
  WeatherRemoteDataSourceImpl({required this.client});

  @override
  Future<WeatherModel> getCurrentWeather({required double latitude, required double longitude}) async {
    final apiUrl =
        "https://api.open-meteo.com/v1/forecast?latitude=$latitude&longitude=$longitude&hourly=temperature_2m,precipitation,relative_humidity_2m,wind_speed_10m,wind_direction_10m,wind_gusts_10m,dew_point_2m,cloud_cover,pressure_msl,weathercode&forecast_days=1";

    final response = await client.get(Uri.parse(apiUrl));

    if (response.statusCode == 200) {
      return WeatherModel.fromJson(response.body);
    } else {
      throw Exception('Failed to load weather data');
    }
  }

  @override
  Future<ForecastModel> getForecast({
    required double latitude,
    required double longitude,
    int days = 7,
  }) async {
    final uri = Uri.https(
      'api.open-meteo.com',
      '/v1/forecast',
      {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'hourly':
            'temperature_2m,relative_humidity_2m,precipitation,wind_speed_10m,wind_direction_10m,wind_gusts_10m,dew_point_2m,cloud_cover,pressure_msl,cloudcover',
        'daily':
            'temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max,wind_speed_10m_max,wind_gusts_10m_max,weathercode',
        'forecast_days': days.toString(),
        'timezone': 'auto',
      },
    );

    final response = await client.get(uri);

    if (response.statusCode == 200) {
      return ForecastModel.fromJson(response.body);
    } else {
      throw Exception('Failed to load weather forecast data');
    }
  }
}