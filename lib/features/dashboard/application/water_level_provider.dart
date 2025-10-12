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

  Future<void> fetchData({int retryCount = 0}) async {
    final station = _currentStation;
    if (station == null) return;
    final obscd = stationToObscd[station.toUpperCase()];
    if (obscd == null) {
      _error = 'Unknown station: $station';
      debugPrint('❌ Unknown station: $station');
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      debugPrint('🌊 Fetching water level for station: $station (obscd: $obscd)');
      // Retrieve the last six 10-minute samples (~1h).
      final list = await _apiClient.fetchRecent(obscd, 6);
      
      if (list.isEmpty) {
        debugPrint('⚠️ No data received for station $station');
        if (retryCount < 2) {
          debugPrint('🔄 Retrying... (attempt ${retryCount + 1}/2)');
          await Future.delayed(Duration(seconds: 2));
          return fetchData(retryCount: retryCount + 1);
        }
        _error = 'No water level data available for this station at this time. The station may be offline or experiencing connectivity issues.';
        _isLoading = false;
        notifyListeners();
        return;
      }
      
      debugPrint('✅ Received ${list.length} water level data points');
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
      debugPrint('✅ Successfully parsed ${_points.length} water level points');
    } on TimeoutException catch (e) {
      debugPrint('⏱️ Water level fetch timeout: $e');
      if (retryCount < 2) {
        debugPrint('🔄 Retrying after timeout... (attempt ${retryCount + 1}/2)');
        await Future.delayed(Duration(seconds: 3));
        return fetchData(retryCount: retryCount + 1);
      }
      _error = 'Connection timeout: Unable to reach PAGASA server. Please check your internet connection and try again.';
    } catch (e) {
      debugPrint('❌ Water level fetch error: $e');
      debugPrint('❌ Error type: ${e.runtimeType}');
      if (retryCount < 2) {
        debugPrint('🔄 Retrying after error... (attempt ${retryCount + 1}/2)');
        await Future.delayed(Duration(seconds: 2));
        return fetchData(retryCount: retryCount + 1);
      }
      
      // Provide more specific error messages
      String errorMessage;
      if (e.toString().contains('Failed to fetch') || e.toString().contains('ClientException')) {
        errorMessage = 'Unable to connect to PAGASA server. This may be due to:\n'
            '• Server maintenance or downtime\n'
            '• Network connectivity issues\n'
            '• CORS restrictions (try using a mobile device instead of web browser)';
      } else if (e.toString().contains('SocketException')) {
        errorMessage = 'No internet connection. Please check your network and try again.';
      } else if (e.toString().contains('FormatException')) {
        errorMessage = 'Received invalid data from server. The API format may have changed.';
      } else {
        errorMessage = 'Failed to load water level data: ${e.toString().replaceAll('Exception: ', '')}';
      }
      _error = errorMessage;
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