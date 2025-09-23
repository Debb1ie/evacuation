import 'package:equatable/equatable.dart';

/// Represents a monitoring station for notifications
class StationModel extends Equatable {
  final String id;
  final String name;
  final String location;
  final double latitude;
  final double longitude;
  final double? baselineWaterLevel;
  final double? alertLevel;
  final double? alarmLevel;
  final double? criticalLevel;
  final bool isActive;
  final DateTime? lastUpdated;

  const StationModel({
    required this.id,
    required this.name,
    required this.location,
    required this.latitude,
    required this.longitude,
    this.baselineWaterLevel,
    this.alertLevel,
    this.alarmLevel,
    this.criticalLevel,
    this.isActive = true,
    this.lastUpdated,
  });

  // Legacy properties for backward compatibility
  double? get warningLevel => alertLevel;

  // For compatibility with old notification logic

  /// Get station status based on water level
  StationStatus getStatus(double? waterLevel) {
    if (waterLevel == null) return StationStatus.unknown;

    if (criticalLevel != null && waterLevel >= criticalLevel!) {
      return StationStatus.critical;
    } else if (alarmLevel != null && waterLevel >= alarmLevel!) {
      return StationStatus.warning; // Alarm maps to warning for notifications
    } else if (alertLevel != null && waterLevel >= alertLevel!) {
      return StationStatus.warning;
    } else {
      return StationStatus.normal;
    }
  }

  /// Create a copy of this station with updated fields
  StationModel copyWith({
    String? id,
    String? name,
    String? location,
    double? latitude,
    double? longitude,
    double? baselineWaterLevel,
    double? alertLevel,
    double? alarmLevel,
    double? criticalLevel,
    bool? isActive,
    DateTime? lastUpdated,
  }) {
    return StationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      baselineWaterLevel: baselineWaterLevel ?? this.baselineWaterLevel,
      alertLevel: alertLevel ?? this.alertLevel,
      alarmLevel: alarmLevel ?? this.alarmLevel,
      criticalLevel: criticalLevel ?? this.criticalLevel,
      isActive: isActive ?? this.isActive,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        location,
        latitude,
        longitude,
        baselineWaterLevel,
        alertLevel,
        alarmLevel,
        criticalLevel,
        isActive,
        lastUpdated,
      ];
}

/// Status of a monitoring station
enum StationStatus {
  unknown('Unknown'),
  normal('Normal'),
  warning('Warning'),
  critical('Critical');

  const StationStatus(this.displayName);
  final String displayName;
}

/// List of predefined monitoring stations
class StationList {
  static const List<StationModel> stations = [
    StationModel(
      id: 'montalban',
      name: 'MONTALBAN',
      location: 'Montalban (Rodriguez), Rizal',
      latitude: 14.7330833333333,
      longitude: 121.130580555556,
      baselineWaterLevel: 22.40,
      alertLevel: 22.40,
      alarmLevel: 23.00,
      criticalLevel: 23.60,
    ),
    StationModel(
      id: 'san_mateo',
      name: 'SAN MATEO',
      location: 'San Mateo, Rizal',
      latitude: 14.6795472222222,
      longitude: 121.1097333333333,
      baselineWaterLevel: 18.00,
      alertLevel: 18.00,
      alarmLevel: 19.00,
      criticalLevel: 20.00,
    ),
    StationModel(
      id: 'nangka',
      name: 'NANGKA',
      location: 'Nangka Bridge, Marikina City',
      latitude: 14.6740222,
      longitude: 121.1093194,
      baselineWaterLevel: 16.50,
      alertLevel: 16.50,
      alarmLevel: 17.10,
      criticalLevel: 17.70,
    ),
    StationModel(
      id: 'tumana_bridge',
      name: 'TUMANA',
      location: 'Tumana Bridge, Marikina City',
      latitude: 14.6564277777778,
      longitude: 121.096508333333,
      baselineWaterLevel: 17.26,
      alertLevel: 17.26,
      alarmLevel: 18.26,
      criticalLevel: 19.26,
    ),
    StationModel(
      id: 'sto_nino',
      name: 'STO NINO',
      location: 'Sto. Niño, Marikina City',
      latitude: 14.6359417,
      longitude: 121.0931222,
      baselineWaterLevel: 15.00,
      alertLevel: 15.00,
      alarmLevel: 16.00,
      criticalLevel: 17.00,
    ),
  ];

  /// Get station by ID
  static StationModel? getStationById(String id) {
    try {
      return stations.firstWhere((station) => station.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get all active stations
  static List<StationModel> getActiveStations() {
    return stations.where((station) => station.isActive).toList();
  }
}