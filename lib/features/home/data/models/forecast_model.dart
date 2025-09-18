import 'dart:convert';

import 'package:marikina_flood_forecast/features/home/domain/entities/forecast.dart';

class ForecastModel {
  final ForecastDailyData daily;
  final ForecastHourlyData hourly;
  final String? timezone;
  final String? timezoneAbbreviation;

  ForecastModel({
    required this.daily,
    required this.hourly,
    this.timezone,
    this.timezoneAbbreviation,
  });

  factory ForecastModel.fromJson(String str) =>
      ForecastModel.fromMap(json.decode(str) as Map<String, dynamic>);

  factory ForecastModel.fromMap(Map<String, dynamic> json) {
    final dailyJson = json['daily'] as Map<String, dynamic>?;
    final hourlyJson = json['hourly'] as Map<String, dynamic>?;

    if (dailyJson == null || hourlyJson == null) {
      throw const FormatException('Missing forecast data');
    }

    return ForecastModel(
      daily: ForecastDailyData.fromMap(dailyJson),
      hourly: ForecastHourlyData.fromMap(hourlyJson),
      timezone: json['timezone'] as String?,
      timezoneAbbreviation: json['timezone_abbreviation'] as String?,
    );
  }

  Forecast toEntity() => Forecast(
        periods: dailyPeriods.map((period) => period.toEntity()).toList(),
      );

  List<ForecastPeriodModel> get dailyPeriods {
    final Map<DateTime, _DailyHourlyAccumulator> hourlyAggregates = {};

    for (var i = 0; i < hourly.time.length; i++) {
      final DateTime timestamp = hourly.time[i];
      final DateTime key = DateTime(timestamp.year, timestamp.month, timestamp.day);
      final accumulator =
          hourlyAggregates.putIfAbsent(key, () => _DailyHourlyAccumulator());

      final double? humidity = i < hourly.relativeHumidity2m.length
          ? hourly.relativeHumidity2m[i].toDouble()
          : null;
      final double? cloudCover = i < hourly.cloudCover.length
          ? hourly.cloudCover[i].toDouble()
          : null;
      final double? windSpeed =
          i < hourly.windSpeed10m.length ? hourly.windSpeed10m[i] : null;

      accumulator.add(
        humidity: humidity,
        cloudCover: cloudCover,
        windSpeed: windSpeed,
      );
    }

    final List<ForecastPeriodModel> periods = [];
    for (var i = 0; i < daily.time.length; i++) {
      final date = daily.time[i];
      final key = DateTime(date.year, date.month, date.day);
      final aggregate = hourlyAggregates[key];

      periods.add(
        ForecastPeriodModel(
          date: date,
          maxTemperature: _valueOrDefault(daily.temperature2mMax, i),
          minTemperature: _valueOrDefault(daily.temperature2mMin, i),
          precipitationTotal: _valueOrDefault(daily.precipitationSum, i),
          precipitationProbabilityMax:
              _intValueOrDefault(daily.precipitationProbabilityMax, i),
          maxWindSpeed: _valueOrDefault(daily.windSpeed10mMax, i),
          maxWindGust: _valueOrDefault(daily.windGusts10mMax, i),
          averageHumidity: aggregate?.humidityAverage ?? 0,
          averageCloudCover: aggregate?.cloudCoverAverage ?? 0,
          averageWindSpeed: aggregate?.windSpeedAverage ?? 0,
          weatherCode: _optionalIntValue(daily.weatherCode, i),
        ),
      );
    }

    return periods;
  }

  double _valueOrDefault(List<double> list, int index, [double fallback = 0]) {
    if (index >= 0 && index < list.length) {
      return list[index];
    }
    return fallback;
  }

  int _intValueOrDefault(List<int> list, int index, [int fallback = 0]) {
    if (index >= 0 && index < list.length) {
      return list[index];
    }
    return fallback;
  }

  int? _optionalIntValue(List<int> list, int index) {
    if (index >= 0 && index < list.length) {
      return list[index];
    }
    return null;
  }
}

class ForecastDailyData {
  final List<DateTime> time;
  final List<double> temperature2mMax;
  final List<double> temperature2mMin;
  final List<double> precipitationSum;
  final List<int> precipitationProbabilityMax;
  final List<double> windSpeed10mMax;
  final List<double> windGusts10mMax;
  final List<int> weatherCode;

  ForecastDailyData({
    required this.time,
    required this.temperature2mMax,
    required this.temperature2mMin,
    required this.precipitationSum,
    required this.precipitationProbabilityMax,
    required this.windSpeed10mMax,
    required this.windGusts10mMax,
    required this.weatherCode,
  });

  factory ForecastDailyData.fromMap(Map<String, dynamic> json) => ForecastDailyData(
        time: _parseTimeList(json['time'] as List<dynamic>?),
        temperature2mMax: _parseDoubleList(json['temperature_2m_max']),
        temperature2mMin: _parseDoubleList(json['temperature_2m_min']),
        precipitationSum: _parseDoubleList(json['precipitation_sum']),
        precipitationProbabilityMax:
            _parseIntList(json['precipitation_probability_max']),
        windSpeed10mMax: _parseDoubleList(json['wind_speed_10m_max']),
        windGusts10mMax: _parseDoubleList(json['wind_gusts_10m_max']),
        weatherCode: _parseIntList(json['weathercode']),
      );
}

class ForecastHourlyData {
  final List<DateTime> time;
  final List<double> temperature2m;
  final List<int> relativeHumidity2m;
  final List<double> precipitation;
  final List<double> windSpeed10m;
  final List<int> cloudCover;

  ForecastHourlyData({
    required this.time,
    required this.temperature2m,
    required this.relativeHumidity2m,
    required this.precipitation,
    required this.windSpeed10m,
    required this.cloudCover,
  });

  factory ForecastHourlyData.fromMap(Map<String, dynamic> json) => ForecastHourlyData(
        time: _parseTimeList(json['time'] as List<dynamic>?),
        temperature2m: _parseDoubleList(json['temperature_2m']),
        relativeHumidity2m: _parseIntList(json['relative_humidity_2m']),
        precipitation: _parseDoubleList(json['precipitation']),
        windSpeed10m: _parseDoubleList(json['wind_speed_10m']),
        cloudCover: _parseIntList(json['cloudcover']),
      );
}

class ForecastPeriodModel {
  final DateTime date;
  final double maxTemperature;
  final double minTemperature;
  final double precipitationTotal;
  final int precipitationProbabilityMax;
  final double averageHumidity;
  final double averageCloudCover;
  final double averageWindSpeed;
  final double maxWindSpeed;
  final double maxWindGust;
  final int? weatherCode;

  ForecastPeriodModel({
    required this.date,
    required this.maxTemperature,
    required this.minTemperature,
    required this.precipitationTotal,
    required this.precipitationProbabilityMax,
    required this.averageHumidity,
    required this.averageCloudCover,
    required this.averageWindSpeed,
    required this.maxWindSpeed,
    required this.maxWindGust,
    this.weatherCode,
  });

  ForecastPeriod toEntity() => ForecastPeriod(
        date: date,
        maxTemperature: maxTemperature,
        minTemperature: minTemperature,
        precipitationTotal: precipitationTotal,
        precipitationProbabilityMax: precipitationProbabilityMax,
        averageHumidity: averageHumidity,
        averageCloudCover: averageCloudCover,
        averageWindSpeed: averageWindSpeed,
        maxWindSpeed: maxWindSpeed,
        maxWindGust: maxWindGust,
        weatherCode: weatherCode,
      );
}

class _DailyHourlyAccumulator {
  double _humidityTotal = 0;
  int _humidityCount = 0;
  double _cloudCoverTotal = 0;
  int _cloudCoverCount = 0;
  double _windSpeedTotal = 0;
  int _windSpeedCount = 0;

  void add({double? humidity, double? cloudCover, double? windSpeed}) {
    if (humidity != null) {
      _humidityTotal += humidity;
      _humidityCount++;
    }

    if (cloudCover != null) {
      _cloudCoverTotal += cloudCover;
      _cloudCoverCount++;
    }

    if (windSpeed != null) {
      _windSpeedTotal += windSpeed;
      _windSpeedCount++;
    }
  }

  double get humidityAverage =>
      _humidityCount == 0 ? 0 : _humidityTotal / _humidityCount;
  double get cloudCoverAverage =>
      _cloudCoverCount == 0 ? 0 : _cloudCoverTotal / _cloudCoverCount;
  double get windSpeedAverage =>
      _windSpeedCount == 0 ? 0 : _windSpeedTotal / _windSpeedCount;
}

List<DateTime> _parseTimeList(List<dynamic>? list) {
  if (list == null) {
    return <DateTime>[];
  }
  return list.map((value) => DateTime.parse(value as String)).toList();
}

List<double> _parseDoubleList(dynamic list) {
  if (list is List) {
    return list
        .map((value) => value == null ? 0.0 : (value as num).toDouble())
        .toList();
  }
  return <double>[];
}

List<int> _parseIntList(dynamic list) {
  if (list is List) {
    return list
        .map((value) => value == null ? 0 : (value as num).toInt())
        .toList();
  }
  return <int>[];
}