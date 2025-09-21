import 'dart:math' as math;

/// Unified model for critical facilities/evacuation centers
class Facility {
  final String name;
  final double lat;
  final double lon;
  final double distance; // in kilometers
  final String type;
  final String? address;
  final int capacity;

  Facility({
    required this.name,
    required this.lat,
    required this.lon,
    required this.distance,
    this.type = 'facility',
    this.address,
    this.capacity = 50,
  });

  /// Create Facility from MapBox Geocoding API response
  factory Facility.fromJson(Map<String, dynamic> json, double userLat, double userLon) {
    // Extract coordinates from MapBox format
    final coordinates = json['center'] as List<dynamic>? ?? [0.0, 0.0];
    final facilityLon = (coordinates[0] as num).toDouble();
    final facilityLat = (coordinates[1] as num).toDouble();

    // Calculate distance
    final distance = _calculateDistance(userLat, userLon, facilityLat, facilityLon);

    // Extract facility name
    final name = json['place_name'] as String? ?? 'Unknown Facility';

    // Extract or infer facility type
    String facilityType = 'facility';
    if (name.toLowerCase().contains('hospital')) {
      facilityType = 'hospital';
    } else if (name.toLowerCase().contains('clinic')) {
      facilityType = 'clinic';
    } else if (name.toLowerCase().contains('health')) {
      facilityType = 'health';
    } else if (name.toLowerCase().contains('school')) {
      facilityType = 'school';
    } else if (name.toLowerCase().contains('police')) {
      facilityType = 'police';
    } else if (name.toLowerCase().contains('fire')) {
      facilityType = 'fire';
    }

    return Facility(
      name: name,
      lat: facilityLat,
      lon: facilityLon,
      distance: distance,
      type: facilityType,
      address: json['place_name'] as String?,
      capacity: _getCapacityByType(facilityType),
    );
  }

  /// Create Facility from MapBox Search Box API response
  factory Facility.fromSearchBox(Map<String, dynamic> json, double userLat, double userLon) {
    final coordinates = json['geometry']?['coordinates'] as List<dynamic>? ?? [0.0, 0.0];
    final facilityLon = (coordinates[0] as num).toDouble();
    final facilityLat = (coordinates[1] as num).toDouble();

    final distance = _calculateDistance(userLat, userLon, facilityLat, facilityLon);

    final name = json['properties']?['name'] as String? ??
        json['text'] as String? ??
        'Unknown Facility';

    String facilityType = 'facility';
    final category = json['properties']?['category'] as String? ?? '';
    if (category.contains('hospital') || category.contains('medical')) {
      facilityType = 'hospital';
    } else if (category.contains('clinic')) {
      facilityType = 'clinic';
    } else if (category.contains('health')) {
      facilityType = 'health';
    } else if (category.contains('school') || category.contains('education')) {
      facilityType = 'school';
    } else if (category.contains('police') || category.contains('law')) {
      facilityType = 'police';
    } else if (category.contains('fire') || category.contains('emergency')) {
      facilityType = 'fire';
    }

    return Facility(
      name: name,
      lat: facilityLat,
      lon: facilityLon,
      distance: distance,
      type: facilityType,
      address: json['properties']?['full_address'] as String? ??
          json['place_name'] as String?,
      capacity: _getCapacityByType(facilityType),
    );
  }

  /// Calculate distance between two points using Haversine formula
  static double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // Earth's radius in kilometers

    final double dLat = _degreesToRadians(lat2 - lat1);
    final double dLon = _degreesToRadians(lon2 - lon1);

    final double a =
        (math.sin(dLat / 2) * math.sin(dLat / 2)) +
            math.cos(_degreesToRadians(lat1)) * math.cos(_degreesToRadians(lat2)) *
                (math.sin(dLon / 2) * math.sin(dLon / 2));

    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  static double _degreesToRadians(double degrees) {
    return degrees * (math.pi / 180);
  }

  /// Get default capacity based on facility type
  static int _getCapacityByType(String type) {
    switch (type.toLowerCase()) {
      case 'hospital':
        return 200;
      case 'clinic':
      case 'health':
        return 50;
      case 'school':
        return 300;
      case 'police':
      case 'fire':
        return 25;
      default:
        return 50;
    }
  }

  /// Get display icon for facility type
  String get displayIcon {
    switch (type.toLowerCase()) {
      case 'hospital':
      case 'clinic':
      case 'health':
        return 'Hospital';
      case 'school':
        return 'School';
      case 'police':
        return 'Police';
      case 'fire':
        return 'Fire';
      default:
        return 'Facility';
    }
  }

  /// Get formatted type string
  String get formattedType {
    switch (type.toLowerCase()) {
      case 'hospital':
        return 'Hospital';
      case 'clinic':
        return 'Clinic';
      case 'health':
        return 'Health Center';
      case 'school':
        return 'School';
      case 'police':
        return 'Police Station';
      case 'fire':
        return 'Fire Station';
      default:
        return 'Facility';
    }
  }

  /// Get formatted distance string
  String get formattedDistance {
    if (distance < 1.0) {
      return '${(distance * 1000).round()} m away';
    } else {
      return '${distance.toStringAsFixed(2)} km away';
    }
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'lat': lat,
      'lon': lon,
      'distance': distance,
      'type': type,
      'address': address,
      'capacity': capacity,
    };
  }

  @override
  String toString() {
    return 'Facility(name: $name, distance: ${distance.toStringAsFixed(2)}km, type: $type)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Facility &&
        other.name == name &&
        other.lat == lat &&
        other.lon == lon;
  }

  @override
  int get hashCode => name.hashCode ^ lat.hashCode ^ lon.hashCode;
}