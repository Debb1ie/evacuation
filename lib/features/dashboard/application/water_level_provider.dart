import 'dart:async';
import 'package:flutter/material.dart';
import '../../../services/water_api_client.dart';

class WaterLevelPoint {
  final DateTime time;
  final double level;
  WaterLevelPoint({required this.time, required this.level});
}

/// Provider that manages fetching and state for water-level data.
class WaterLevelProvider with ChangeNotifier {
  WaterLevelProvider(this._apiClient);

  final WaterApiClient _apiClient;

  static const Map<String, String> stationToObscd = {
    'NANGKA': '11103202',
    'SAN MATEO-1': '11103201',
    'SAN MATEO': '11103201',
    'STO NINO': '11104201',
    'MONTALBAN': '11102202',
    'TUMANA': '11103203',
  };

  String? _currentStation;
  List<WaterLevelPoint> _points = [];
  bool _isLoading = false;
  String? _error;
  Timer? _refreshTimer;

  List<WaterLevelPoint> get points => _points;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void updateStation(String station) {
    if (_currentStation != station) {
      _currentStation = station;
      fetchData();
      _refreshTimer?.cancel();
      _refreshTimer =
          Timer.periodic(const Duration(minutes: 10), (_) => fetchData());
    }
  }

  Future<void> fetchData() async {
    final station = _currentStation;
    if (station == null) return;
    final obscd = stationToObscd[station.toUpperCase()];
    if (obscd == null) {
      _error = 'Unknown station';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Retrieve the last six 10-minute samples (~1h).
      final list = await _apiClient.fetchRecent(obscd, 6);
      final parsed = list.map((e) {
        final raw = e['wl'].toString();
        final cleaned = raw.replaceAll(RegExp(r'[^0-9.\-+]'), '');
        double level = double.tryParse(cleaned) ?? 0.0;
        if (level < 0) level = 0.0;
        final timestr = e['timestr']?.toString() ?? '';
        DateTime time;
        try {
          time = DateTime.parse(timestr.replaceFirst(' ', 'T'));
        } catch (_) {
          time = DateTime.fromMillisecondsSinceEpoch(0);
        }
        return WaterLevelPoint(time: time, level: level);
      }).toList()
        ..sort((a, b) => a.time.compareTo(b.time));
      _points = parsed;
    } catch (e) {
      _error = 'Failed to fetch water levels';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetches the last hour of readings in 10-minute intervals.
  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}