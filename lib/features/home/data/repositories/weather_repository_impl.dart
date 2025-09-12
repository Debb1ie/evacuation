import '../datasources/weather_remote_data_source.dart';
import '../../domain/repositories/weather_repository.dart';
import '../models/weather_model.dart';

class WeatherRepositoryImpl implements WeatherRepository {
  final WeatherRemoteDataSource remoteDataSource;

  WeatherRepositoryImpl({required this.remoteDataSource});

  @override
  Future<CurrentWeather> getCurrentWeather({
    required double latitude,
    required double longitude,
  }) async {
    // Pass the received latitude and longitude down to the data source.
    final weatherModel = await remoteDataSource.getCurrentWeather(
      latitude: latitude,
      longitude: longitude,
    );
    
    return weatherModel.hourly.current;
  }
}