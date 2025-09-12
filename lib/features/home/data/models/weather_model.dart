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
  final List<double> temperature2m;
  final List<double> precipitation;
  final List<int> relativeHumidity2m;
  final List<double> windSpeed10m;
  final List<int> weathercode;

  HourlyData({
    required this.time,
    required this.temperature2m,
    required this.precipitation,
    required this.relativeHumidity2m,
    required this.windSpeed10m,
    required this.weathercode,
  });

  factory HourlyData.fromMap(Map<String, dynamic> json) => HourlyData(
        time: List<DateTime>.from(json["time"].map((x) => DateTime.parse(x))),
        temperature2m: List<double>.from(json["temperature_2m"].map((x) => x?.toDouble())),
        precipitation: List<double>.from(json["precipitation"].map((x) => x?.toDouble())),
        relativeHumidity2m: List<int>.from(json["relative_humidity_2m"].map((x) => x)),
        windSpeed10m: List<double>.from(json["wind_speed_10m"].map((x) => x?.toDouble())),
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
      temperature: temperature2m[currentIndex],
      precipitation: precipitation[currentIndex],
      humidity: relativeHumidity2m[currentIndex],
      windSpeed: windSpeed10m[currentIndex],
      weatherCode:
          weathercode.isNotEmpty ? weathercode[currentIndex] : null,
      // placeholder for river level for now.
      riverLevel: 13.2,
    );
  }
}

// simplified "Entity" that UI will use.
// it doesn't care about lists or parsing, just the final values.
class CurrentWeather {
  final double riverLevel;
  final double temperature;
  final double precipitation;
  final int humidity;
  final double windSpeed;
  final int? weatherCode;

  CurrentWeather({
    required this.riverLevel,
    required this.temperature,
    required this.precipitation,
    required this.humidity,
    required this.windSpeed,
    this.weatherCode,
  });
}