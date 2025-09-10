import '../datasources/weather_remote_data_source.dart';
import '../../domain/repositories/weather_repository.dart';
import '../models/weather_model.dart';

class WeatherRepositoryImpl implements WeatherRepository {
  final WeatherRemoteDataSource remoteDataSource;

  WeatherRepositoryImpl({required this.remoteDataSource});

  @override
  Future<CurrentWeather> getCurrentWeather() async {
    final weatherModel = await remoteDataSource.getCurrentWeather();
    // This repository's job is to convert the complex model into the simple entity the UI needs.
    return weatherModel.hourly.current;
  }
}