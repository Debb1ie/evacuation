import 'package:equatable/equatable.dart';

/// Represents a monitoring station for notifications
class StationModel extends Equatable {
  final String id;
  final String name;
  final String location;
  final double latitude;
  final double longitude;
  final double? warningLevel;
  final double? criticalLevel;
  final bool isActive;
  final DateTime? lastUpdated;

  const StationModel({
    required this.id,
    required this.name,
    required this.location,
    required this.latitude,
    required this.longitude,
    this.warningLevel,
    this.criticalLevel,
    this.isActive = true,
    this.lastUpdated,
  });

  /// Get station status based on water level
  StationStatus getStatus(double? waterLevel) {
    if (waterLevel == null) return StationStatus.unknown;

    if (criticalLevel != null && waterLevel >= criticalLevel!) {
      return StationStatus.critical;
    } else if (warningLevel != null && waterLevel >= warningLevel!) {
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
    double? warningLevel,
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
      warningLevel: warningLevel ?? this.warningLevel,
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
        warningLevel,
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
      name: 'Montalban',
      location: 'Montalban, Rizal',
      latitude: 14.7333,
      longitude: 121.1333,
      warningLevel: 15.0,
      criticalLevel: 18.0,
    ),
    StationModel(
      id: 'san_mateo',
      name: 'San Mateo',
      location: 'San Mateo, Rizal',
      latitude: 14.6833,
      longitude: 121.1167,
      warningLevel: 14.5,
      criticalLevel: 17.5,
    ),
    StationModel(
      id: 'nangka',
      name: 'Nangka',
      location: 'Nangka, Marikina',
      latitude: 14.6667,
      longitude: 121.1000,
      warningLevel: 14.0,
      criticalLevel: 17.0,
    ),
    StationModel(
      id: 'tumana_bridge',
      name: 'Tumana Bridge',
      location: 'Tumana, Marikina',
      latitude: 14.6500,
      longitude: 121.0833,
      warningLevel: 13.5,
      criticalLevel: 16.5,
    ),
    StationModel(
      id: 'sto_nino',
      name: 'Sto. Niño',
      location: 'Sto. Niño, Marikina',
      latitude: 14.6333,
      longitude: 121.0667,
      warningLevel: 13.0,
      criticalLevel: 16.0,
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