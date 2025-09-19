import 'dart:convert';

// main model that will be parsed from the JSON string.
class WeatherModel {
  final HourlyData hourly;

  WeatherModel({required this.hourly});

  factory WeatherModel.fromJson(String str) =>
      WeatherModel.fromMap(json.decode(str));

  factory WeatherModel.fromMap(Map<String, dynamic> json) => WeatherModel(
        hourly: HourlyData.fromMap(json["hourly"]),
      );
}

// This model represents the "hourly" object in the JSON.
class HourlyData {
  final List<DateTime> time;
  final List<double?> temperature2m;
  final List<double?> precipitation;
  final List<int?> relativeHumidity2m;
  final List<double?> windSpeed10m;
  final List<double?> windDirection10m;
  final List<double?> windGusts10m;
  final List<double?> dewPoint2m;
  final List<double?> cloudCover;
  final List<double?> pressureMsl;
  final List<int> weathercode;

  HourlyData({
    required this.time,
    required this.temperature2m,
    required this.precipitation,
    required this.relativeHumidity2m,
    required this.windSpeed10m,
    required this.windDirection10m,
    required this.windGusts10m,
    required this.dewPoint2m,
    required this.cloudCover,
    required this.pressureMsl,
    required this.weathercode,
  });

  factory HourlyData.fromMap(Map<String, dynamic> json) => HourlyData(
        time: List<DateTime>.from(json["time"].map((x) => DateTime.parse(x))),
        temperature2m: List<double?>.from(json["temperature_2m"]?.map((x) => x?.toDouble()) ?? []),
        precipitation: List<double?>.from(json["precipitation"]?.map((x) => x?.toDouble()) ?? []),
        relativeHumidity2m: List<int?>.from(json["relative_humidity_2m"]?.map((x) => x) ?? []),
        windSpeed10m: List<double?>.from(json["wind_speed_10m"]?.map((x) => x?.toDouble()) ?? []),
        windDirection10m: List<double?>.from(json["wind_direction_10m"]?.map((x) => x?.toDouble()) ?? []),
        windGusts10m: List<double?>.from(json["wind_gusts_10m"]?.map((x) => x?.toDouble()) ?? []),
        dewPoint2m: List<double?>.from(json["dew_point_2m"]?.map((x) => x?.toDouble()) ?? []),
        cloudCover: List<double?>.from(json["cloud_cover"]?.map((x) => x?.toDouble()) ?? []),
        pressureMsl: List<double?>.from(json["pressure_msl"]?.map((x) => x?.toDouble()) ?? []),
        weathercode: json["weathercode"] == null
            ? []
            : List<int>.from(json["weathercode"].map((x) => x)),
      );

  // helper method to get the data for the *current* hour.
  CurrentWeather get current {
    final now = DateTime.now();
    // Find the index of the time that is closest to now.
    int currentIndex = time.indexWhere((t) => t.isAfter(now));
    if (currentIndex == -1) {
      // If no time is after now, it means we are at the end of the day.
      currentIndex = time.length - 1;
    } else if (currentIndex > 0) {
      // Get the previous hour's data which is the most current.
      currentIndex = currentIndex - 1;
    }

    return CurrentWeather(
      temperature: temperature2m[currentIndex] ?? 0.0,
      precipitation: precipitation[currentIndex] ?? 0.0,
      humidity: relativeHumidity2m[currentIndex] ?? 0,
      windSpeed: windSpeed10m[currentIndex] ?? 0.0,
      windDirection: windDirection10m[currentIndex] ?? 0.0,
      windGusts: windGusts10m[currentIndex] ?? 0.0,
      dewPoint: dewPoint2m[currentIndex] ?? 0.0,
      cloudCover: cloudCover[currentIndex] ?? 0.0,
      pressure: pressureMsl[currentIndex] ?? 1013.25, // Standard sea level pressure
      weatherCode:
          weathercode.isNotEmpty ? weathercode[currentIndex] : null,
      // placeholder for river level for now.
    );
  }
}

// simplified "Entity" that UI will use.
// it doesn't care about lists or parsing, just the final values.
class CurrentWeather {
  final double temperature;
  final double precipitation;
  final int humidity;
  final double windSpeed;
  final double windDirection;
  final double windGusts;
  final double dewPoint;
  final double cloudCover;
  final double pressure;
  final int? weatherCode;

  CurrentWeather({
    required this.temperature,
    required this.precipitation,
    required this.humidity,
    required this.windSpeed,
    required this.windDirection,
    required this.windGusts,
    required this.dewPoint,
    required this.cloudCover,
    required this.pressure,
    this.weatherCode,
  });
}