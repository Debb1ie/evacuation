import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:marikina_flood_forecast/features/home/domain/entities/station_model.dart';

class ForecastProvider with ChangeNotifier {
  ForecastProvider({http.Client? client})
      : _client = client ?? http.Client(),
        _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;

  Station? _currentStation;
  int? _lastStationVersion;
  bool _isLoading = false;
  bool _pendingRefresh = false;
  String? _error;
  DateTime? _lastUpdated;
  List<ForecastPeriod> _periods = const [];

  List<ForecastPeriod> get periods => List.unmodifiable(_periods);
  bool get isLoading => _isLoading;
  String? get error => _error;
  DateTime? get lastUpdated => _lastUpdated;
  Station? get station => _currentStation;

  void syncWithStation(Station station, int version) {
    final stationChanged = _currentStation != station;
    final versionChanged = _lastStationVersion != version;
    _currentStation = station;

    if (stationChanged) {
      _lastStationVersion = version;
      _pendingRefresh = false;
      fetchForecastForCurrentStation(force: true);
      return;
    }

    if (versionChanged) {
      _lastStationVersion = version;
      if (_isLoading) {
        _pendingRefresh = true;
      } else {
        fetchForecastForCurrentStation(force: true);
      }
      return;
    }

    _lastStationVersion = version;

    if (_periods.isEmpty && !_isLoading) {
      fetchForecastForCurrentStation(force: true);
    }
  }

  Future<void> refresh() async {
    await fetchForecastForCurrentStation(force: true);
  }

  Future<void> fetchForecastForCurrentStation({bool force = false}) async {
    final station = _currentStation;
    if (station == null) return;

    if (_isLoading) {
      if (force) {
        _pendingRefresh = true;
      }
      return;
    }

    _isLoading = true;
    _error = null;
    _pendingRefresh = false;
    notifyListeners();

    try {
      final periods = await _fetchForecast(
        latitude: station.latitude,
        longitude: station.longitude,
      );

      _periods = periods;
      _lastUpdated = DateTime.now();
    } catch (e, stack) {
      debugPrint('Failed to load forecast: $e');
      debugPrintStack(stackTrace: stack);
      _error = 'Failed to load forecast data. Please try again.';
      if (_periods.isEmpty) {
        _lastUpdated = null;
      }
    } finally {
      _isLoading = false;
      notifyListeners();

      if (_pendingRefresh) {
        _pendingRefresh = false;
        fetchForecastForCurrentStation(force: true);
      }
    }
  }

  Future<List<ForecastPeriod>> _fetchForecast({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast?latitude=$latitude&longitude=$longitude&hourly=temperature_2m,relative_humidity_2m,dew_point_2m,wind_speed_10m,wind_direction_10m,wind_gusts_10m,cloud_cover,precipitation,pressure_msl,weathercode&daily=wind_gusts_10m_max&forecast_days=5&timezone=auto',
    );
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Forecast request failed (${response.statusCode})');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return _buildForecastPeriods(data);
  }

  List<ForecastPeriod> _buildForecastPeriods(Map<String, dynamic> data) {
    final hourly = data['hourly'] as Map<String, dynamic>?;
    final daily = data['daily'] as Map<String, dynamic>?;
    if (hourly == null) return [];

    final times = _parseTimeList(hourly['time']);
    final temperatures = _parseDoubleList(hourly['temperature_2m']);
    final humidities = _parseDoubleList(hourly['relative_humidity_2m']);
    final dewPoints = _parseDoubleList(hourly['dew_point_2m']);
    final winds = _parseDoubleList(hourly['wind_speed_10m']);
    final windDirections = _parseDoubleList(hourly['wind_direction_10m']);
    final windGusts = _parseDoubleList(hourly['wind_gusts_10m']);
    final cloudCovers = _parseDoubleList(hourly['cloud_cover']);
    final precipitations = _parseDoubleList(hourly['precipitation']);
    final pressures = _parseDoubleList(hourly['pressure_msl']);
    final weatherCodes = _parseIntList(hourly['weathercode']);

    // Parse daily wind gusts
    final dailyWindGusts = daily != null ? _parseDoubleList(daily['wind_gusts_10m_max']) : <double?>[];
    final dailyTimes = daily != null ? _parseTimeList(daily['time']) : <DateTime>[];

    final buckets = <DateTime, _ForecastAccumulator>{};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (var i = 0; i < times.length; i++) {
      final timestamp = times[i];
      final dayKey = DateTime(timestamp.year, timestamp.month, timestamp.day);
      if (dayKey.isBefore(today)) continue;

      final bucket = buckets.putIfAbsent(dayKey, () => _ForecastAccumulator());
      
      // Find daily wind gust for this day
      double? dailyWindGust;
      for (var j = 0; j < dailyTimes.length; j++) {
        final dailyDate = DateTime(dailyTimes[j].year, dailyTimes[j].month, dailyTimes[j].day);
        if (dailyDate.isAtSameMomentAs(dayKey) && j < dailyWindGusts.length) {
          dailyWindGust = dailyWindGusts[j];
          break;
        }
      }

      bucket.add(
        timestamp: timestamp,
        temperature: i < temperatures.length ? temperatures[i] : null,
        humidity: i < humidities.length ? humidities[i] : null,
        dewPoint: i < dewPoints.length ? dewPoints[i] : null,
        windSpeed: i < winds.length ? winds[i] : null,
        windDirection: i < windDirections.length ? windDirections[i] : null,
        windGusts: i < windGusts.length ? windGusts[i] : null,
        cloudCover: i < cloudCovers.length ? cloudCovers[i] : null,
        precipitation: i < precipitations.length ? precipitations[i] : null,
        pressure: i < pressures.length ? pressures[i] : null,
        weatherCode: i < weatherCodes.length ? weatherCodes[i] : null,
        dailyWindGust: dailyWindGust,
      );
    }

    final orderedDates = buckets.keys.toList()..sort();
    final result = <ForecastPeriod>[];
    for (final date in orderedDates) {
      final period = buckets[date]!.build(date);
      if (period != null) {
        result.add(period);
      }
      if (result.length >= 5) break;
    }

    return result;
  }

  List<DateTime> _parseTimeList(dynamic raw) {
    if (raw is List) {
      return raw
          .map<DateTime?>((value) {
            if (value == null) return null;
            try {
              return DateTime.parse(value.toString()).toLocal();
            } catch (_) {
              return null;
            }
          })
          .whereType<DateTime>()
          .toList();
    }
    return const [];
  }

  List<double?> _parseDoubleList(dynamic raw) {
    if (raw is List) {
      return raw
          .map<double?>((value) {
            if (value == null) return null;
            if (value is num) return value.toDouble();
            return double.tryParse(value.toString());
          })
          .toList();
    }
    return const [];
  }

  List<int?> _parseIntList(dynamic raw) {
    if (raw is List) {
      return raw
          .map<int?>((value) {
            if (value == null) return null;
            if (value is num) return value.toInt();
            return int.tryParse(value.toString());
          })
          .toList();
    }
    return const [];
  }

  @override
  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
    super.dispose();
  }
}

class _ForecastAccumulator {
  final List<ForecastHourlyEntry> _entries = [];
  final List<double> _temperatures = [];
  final List<double> _humidities = [];
  final List<double> _dewPoints = [];
  final List<double> _windSpeeds = [];
  final List<double> _windDirections = [];
  final List<double> _windGusts = [];
  final List<double> _cloudCovers = [];
  final List<double> _precipitations = [];
  final List<double> _pressures = [];
  final Map<int, int> _weatherCounts = {};
  double? _dailyWindGust;

  void add({
    required DateTime timestamp,
    double? temperature,
    double? humidity,
    double? dewPoint,
    double? windSpeed,
    double? windDirection,
    double? windGusts,
    double? cloudCover,
    double? precipitation,
    double? pressure,
    int? weatherCode,
    double? dailyWindGust,
  }) {
    if (temperature == null &&
        humidity == null &&
        dewPoint == null &&
        windSpeed == null &&
        windDirection == null &&
        windGusts == null &&
        cloudCover == null &&
        precipitation == null &&
        pressure == null &&
        weatherCode == null) {
      return;
    }

    _entries.add(
      ForecastHourlyEntry(
        timestamp: timestamp,
        temperature: temperature,
        humidity: humidity,
        dewPoint: dewPoint,
        windSpeed: windSpeed,
        windDirection: windDirection,
        windGusts: windGusts,
        cloudCover: cloudCover,
        precipitation: precipitation,
        pressure: pressure,
        weatherCode: weatherCode,
      ),
    );
    
    if (temperature != null) _temperatures.add(temperature);
    if (humidity != null) _humidities.add(humidity);
    if (dewPoint != null) _dewPoints.add(dewPoint);
    if (windSpeed != null) _windSpeeds.add(windSpeed);
    if (windDirection != null) _windDirections.add(windDirection);
    if (windGusts != null) _windGusts.add(windGusts);
    if (cloudCover != null) _cloudCovers.add(cloudCover);
    if (precipitation != null) _precipitations.add(precipitation);
    if (pressure != null) _pressures.add(pressure);
    if (weatherCode != null) {
      _weatherCounts[weatherCode] = (_weatherCounts[weatherCode] ?? 0) + 1;
    }
    if (dailyWindGust != null) {
      _dailyWindGust = dailyWindGust;
    }
  }

  ForecastPeriod? build(DateTime date) {
    if (_temperatures.isEmpty || _entries.isEmpty) return null;

    final avgTemp =
        _temperatures.reduce((value, element) => value + element) /
            _temperatures.length;
    final minTemp = _temperatures.reduce(min);
    final maxTemp = _temperatures.reduce(max);

    double avgHumidity = 0;
    if (_humidities.isNotEmpty) {
      avgHumidity =
          _humidities.reduce((value, element) => value + element) /
              _humidities.length;
    }

    double avgDewPoint = 0;
    if (_dewPoints.isNotEmpty) {
      avgDewPoint =
          _dewPoints.reduce((value, element) => value + element) /
              _dewPoints.length;
    }

    double avgWind = 0;
    if (_windSpeeds.isNotEmpty) {
      avgWind =
          _windSpeeds.reduce((value, element) => value + element) /
              _windSpeeds.length;
    }

    double avgWindDirection = 0;
    if (_windDirections.isNotEmpty) {
      // Calculate circular mean for wind direction
      double sinSum = 0;
      double cosSum = 0;
      for (final direction in _windDirections) {
        final radians = direction * pi / 180;
        sinSum += sin(radians);
        cosSum += cos(radians);
      }
      avgWindDirection = (atan2(sinSum, cosSum) * 180 / pi + 360) % 360;
    }

    double maxWindGust = 0;
    if (_windGusts.isNotEmpty) {
      maxWindGust = _windGusts.reduce(max);
    }
    // Use daily wind gust if available and higher
    if (_dailyWindGust != null && _dailyWindGust! > maxWindGust) {
      maxWindGust = _dailyWindGust!;
    }

    double avgCloudCover = 0;
    if (_cloudCovers.isNotEmpty) {
      avgCloudCover =
          _cloudCovers.reduce((value, element) => value + element) /
              _cloudCovers.length;
    }

    double totalPrecipitation = 0;
    if (_precipitations.isNotEmpty) {
      totalPrecipitation =
          _precipitations.reduce((value, element) => value + element);
    }

    double avgPressure = 0;
    if (_pressures.isNotEmpty) {
      avgPressure =
          _pressures.reduce((value, element) => value + element) /
              _pressures.length;
    }

    int? weatherCode;
    if (_weatherCounts.isNotEmpty) {
      weatherCode = _weatherCounts.entries
          .reduce((value, element) => value.value >= element.value ? value : element)
          .key;
    }

    final sortedEntries = List<ForecastHourlyEntry>.from(_entries)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    return ForecastPeriod(
      date: date,
      averageTemperature: avgTemp,
      minTemperature: minTemp,
      maxTemperature: maxTemp,
      humidity: avgHumidity,
      dewPoint: avgDewPoint,
      windSpeed: avgWind,
      windDirection: avgWindDirection,
      windGusts: maxWindGust,
      cloudCover: avgCloudCover,
      precipitation: totalPrecipitation,
      pressure: avgPressure,
      weatherCode: weatherCode,
      hourlyEntries: sortedEntries,
    );
  }
}

class ForecastPeriod {
  ForecastPeriod({
    required this.date,
    required this.averageTemperature,
    required this.minTemperature,
    required this.maxTemperature,
    required this.humidity,
    required this.dewPoint,
    required this.windSpeed,
    required this.windDirection,
    required this.windGusts,
    required this.cloudCover,
    required this.precipitation,
    required this.pressure,
    required this.weatherCode,
    required List<ForecastHourlyEntry> hourlyEntries,
  }) : hourlyEntries = List.unmodifiable(hourlyEntries);

  final DateTime date;
  final double averageTemperature;
  final double minTemperature;
  final double maxTemperature;
  final double humidity;
  final double dewPoint;
  final double windSpeed;
  final double windDirection;
  final double windGusts;
  final double cloudCover;
  final double precipitation;
  final double pressure;
  final int? weatherCode;
  final List<ForecastHourlyEntry> hourlyEntries;

  ForecastHourlyEntry? entryAt(DateTime timestamp) {
    for (final entry in hourlyEntries) {
      if (entry.timestamp.isAtSameMomentAs(timestamp)) {
        return entry;
      }
    }
    return null;
  }

  ForecastHourlyEntry? nearestUpcomingEntry([DateTime? reference]) {
    if (hourlyEntries.isEmpty) return null;
    final base = reference ?? DateTime.now();
    for (final entry in hourlyEntries) {
      if (!entry.timestamp.isBefore(base)) {
        return entry;
      }
    }
    return hourlyEntries.last;
  }

  static const _weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  String get dayLabel {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final difference = target.difference(today).inDays;

    if (difference == 0) return 'Today';
    if (difference == 1) return 'Tomorrow';
    final weekdayIndex = target.weekday - 1;
    if (weekdayIndex >= 0 && weekdayIndex < _weekdayLabels.length) {
      return _weekdayLabels[weekdayIndex];
    }
    return '${target.month}/${target.day}';
  }
}

class ForecastHourlyEntry {
  const ForecastHourlyEntry({
    required this.timestamp,
    this.temperature,
    this.humidity,
    this.dewPoint,
    this.windSpeed,
    this.windDirection,
    this.windGusts,
    this.cloudCover,
    this.precipitation,
    this.pressure,
    this.weatherCode,
  });

  final DateTime timestamp;
  final double? temperature;
  final double? humidity;
  final double? dewPoint;
  final double? windSpeed;
  final double? windDirection;
  final double? windGusts;
  final double? cloudCover;
  final double? precipitation;
  final double? pressure;
  final int? weatherCode;
}