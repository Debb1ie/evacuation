import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:marikina_flood_forecast/core/constants.dart';
import '../models/critical_facility.dart';

class MapboxService {
  static const String _baseUrl = 'https://api.mapbox.com';
  static const String _searchEndpoint = '/geocoding/v5/mapbox.places';
  static const String _directionsEndpoint = '/directions/v5/mapbox/driving';

  static final Logger _logger = Logger();

  /// Get evacuation centers specifically for Marikina areas
  static Future<List<Facility>> getEvacuationCenters(
      double lat,
      double lon,
      double radiusInMeters,
      ) async {
    _logger.i('🏢 Fetching evacuation centers near: $lat, $lon (radius: ${radiusInMeters/1000}km)');

    final List<Facility> allFacilities = [];

    try {
      // Search for specific evacuation-related facilities
      final evacuationQueries = [
        'evacuation center',
        'emergency shelter',
        'community center',
        'barangay hall',
        'school evacuation',
        'gymnasium',
        'covered court',
        'multipurpose hall',
        'civic center',
        'disaster center',
        'relief center',
        'emergency facility'
      ];

      for (String query in evacuationQueries) {
        try {
          final facilities = await _searchEvacuationFacilities(
            lat,
            lon,
            query,
            radiusInMeters,
          );
          allFacilities.addAll(facilities);
          _logger.d('Found ${facilities.length} facilities for "$query"');
        } catch (e) {
          _logger.w('Error searching for $query: $e');
        }
      }

      // Also search for schools and community centers as backup evacuation sites
      final backupQueries = [
        'school marikina',
        'elementary school',
        'high school',
        'barangay marikina',
        'community center marikina'
      ];

      for (String query in backupQueries) {
        try {
          final facilities = await _searchEvacuationFacilities(
            lat,
            lon,
            query,
            radiusInMeters,
          );
          // Mark these as backup evacuation sites
          final backupFacilities = facilities.map((f) => Facility(
            name: '${f.name} (Evacuation Site)',
            lat: f.lat,
            lon: f.lon,
            distance: f.distance,
            type: 'evacuation',
            address: f.address,
            capacity: f.capacity * 2, // Schools typically have higher capacity
          )).toList();

          allFacilities.addAll(backupFacilities);
          _logger.d('Found ${facilities.length} backup evacuation sites for "$query"');
        } catch (e) {
          _logger.w('Error searching for backup sites $query: $e');
        }
      }

      // Remove duplicates and sort by distance
      final uniqueFacilities = _removeDuplicates(allFacilities);
      uniqueFacilities.sort((a, b) => a.distance.compareTo(b.distance));

      // Filter to only include facilities within Marikina and the specified radius
      final marikinaBounds = _isWithinMarikinaCity(lat, lon);
      final filteredFacilities = uniqueFacilities.where((facility) {
        final withinRadius = facility.distance <= (radiusInMeters / 1000);
        final inMarikina = _isWithinMarikinaCity(facility.lat, facility.lon);
        return withinRadius && inMarikina;
      }).toList();

      // Limit to 5 closest as requested
      final limitedFacilities = filteredFacilities.take(5).toList();

      _logger.i('✅ Found ${limitedFacilities.length} evacuation centers within ${radiusInMeters/1000}km in Marikina');

      // If we found less than 5, add some known evacuation centers
      if (limitedFacilities.length < 5) {
        final knownCenters = await _getKnownEvacuationCenters(lat, lon);
        for (var center in knownCenters) {
          if (limitedFacilities.length >= 5) break;
          if (!limitedFacilities.any((f) => _calculateDistance(f.lat, f.lon, center.lat, center.lon) < 0.1)) {
            limitedFacilities.add(center);
          }
        }
      }

      return limitedFacilities;
    } catch (e) {
      _logger.e('❌ Error getting evacuation centers: $e');
      // Return known evacuation centers as fallback
      return await _getKnownEvacuationCenters(lat, lon);
    }
  }

  /// Get known evacuation centers in Marikina (fallback data)
  static Future<List<Facility>> _getKnownEvacuationCenters(double userLat, double userLon) async {
    final knownCenters = [
      {
        'name': 'Marikina Sports Center (Evacuation Site)',
        'lat': 14.6320,
        'lon': 121.1086,
        'area': 'Marikina Heights'
      },
      {
        'name': 'Tumana Elementary School (Evacuation Center)',
        'lat': 14.6250,
        'lon': 121.0890,
        'area': 'Tumana'
      },
      {
        'name': 'Santo Niño Elementary School (Evacuation Site)',
        'lat': 14.6450,
        'lon': 121.0980,
        'area': 'Santo Niño'
      },
      {
        'name': 'San Mateo Community Center',
        'lat': 14.6720,
        'lon': 121.1200,
        'area': 'San Mateo'
      },
      {
        'name': 'Nangka Barangay Hall (Evacuation Center)',
        'lat': 14.6729,
        'lon': 121.1092,
        'area': 'Nangka'
      },
      {
        'name': 'Montalban Elementary School (Emergency Shelter)',
        'lat': 14.6850,
        'lon': 121.1100,
        'area': 'Montalban'
      },
    ];

    return knownCenters.map((center) {
      final distance = _calculateDistance(userLat, userLon, center['lat'] as double, center['lon'] as double);
      return Facility(
        name: center['name'] as String,
        lat: center['lat'] as double,
        lon: center['lon'] as double,
        distance: distance,
        type: 'evacuation',
        address: '${center['area']}, Marikina City',
        capacity: 200,
      );
    }).toList()..sort((a, b) => a.distance.compareTo(b.distance));
  }

  /// Search for evacuation facilities by query using Mapbox Geocoding API
  static Future<List<Facility>> _searchEvacuationFacilities(
      double lat,
      double lon,
      String query,
      double radiusInMeters,
      ) async {
    try {
      final radiusInKm = radiusInMeters / 1000;
      final bbox = _calculateBoundingBox(lat, lon, radiusInKm);

      // Add "Marikina" to the query to focus on Marikina City
      final searchQuery = '$query Marikina City Philippines';

      final url = Uri.parse(
        '$_baseUrl$_searchEndpoint/$searchQuery.json'
            '?access_token=${AppConstants.mapboxToken}'
            '&bbox=${bbox['minLon']},${bbox['minLat']},${bbox['maxLon']},${bbox['maxLat']}'
            '&limit=10'
            '&country=ph'
            '&proximity=$lon,$lat',
      );

      _logger.d('🌐 API Request: $url');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final features = data['features'] as List<dynamic>? ?? [];

        _logger.d('📡 API Response: ${features.length} features for "$query"');

        return features.map((feature) {
          final convertedFeature = {
            'place_name': feature['text'] ?? feature['place_name'] ?? 'Unknown Evacuation Center',
            'center': feature['geometry']['coordinates'],
            'properties': feature['properties'] ?? {},
          };

          final facility = Facility.fromJson(convertedFeature, lat, lon);

          // Override type to evacuation for evacuation-specific queries
          if (query.contains('evacuation') || query.contains('emergency') || query.contains('shelter')) {
            return Facility(
              name: facility.name,
              lat: facility.lat,
              lon: facility.lon,
              distance: facility.distance,
              type: 'evacuation',
              address: facility.address,
              capacity: 150, // Default evacuation center capacity
            );
          }

          return facility;
        }).where((facility) {
          return facility.distance <= radiusInKm && _isWithinMarikinaCity(facility.lat, facility.lon);
        }).toList();
      } else {
        _logger.w('❌ Mapbox API error for $query: ${response.statusCode} - ${response.body}');
        return [];
      }
    } catch (e) {
      _logger.e('❌ Error searching for $query: $e');
      return [];
    }
  }

  /// Check if coordinates are within Marikina City bounds
  static bool _isWithinMarikinaCity(double lat, double lon) {
    return lat >= AppConstants.marikinaCityLatMin &&
        lat <= AppConstants.marikinaCityLatMax &&
        lon >= AppConstants.marikinaCityLonMin &&
        lon <= AppConstants.marikinaCityLonMax;
  }

  /// Get route between two points using Mapbox Directions API
  static Future<Map<String, dynamic>?> getDetailedRoute(
      double startLat,
      double startLon,
      double endLat,
      double endLon,
      ) async {
    try {
      _logger.i('🗺️ Getting detailed route from $startLat,$startLon to $endLat,$endLon');

      final url = Uri.parse(
        '$_baseUrl$_directionsEndpoint/$startLon,$startLat;$endLon,$endLat'
            '?access_token=${AppConstants.mapboxToken}'
            '&geometries=geojson'
            '&overview=full'
            '&steps=true'
            '&voice_instructions=true'
            '&banner_instructions=true',
      );

      _logger.d('🌐 Directions API Request: $url');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final routes = data['routes'] as List<dynamic>? ?? [];

        if (routes.isNotEmpty) {
          final route = routes[0];
          final geometry = route['geometry'];
          final coordinates = geometry['coordinates'] as List<dynamic>;

          final routePoints = coordinates.map<List<double>>((coord) {
            return [
              (coord[0] as num).toDouble(),
              (coord[1] as num).toDouble(),
            ];
          }).toList();

          final duration = route['duration'] as num? ?? 0;
          final distance = route['distance'] as num? ?? 0;

          _logger.i('✅ Route found with ${routePoints.length} points');
          _logger.i('📏 Distance: ${(distance/1000).toStringAsFixed(2)} km, Duration: ${(duration/60).toStringAsFixed(1)} min');

          return {
            'coordinates': routePoints,
            'duration': duration, // in seconds
            'distance': distance, // in meters
            'duration_formatted': '${(duration/60).toStringAsFixed(0)} min',
            'distance_formatted': '${(distance/1000).toStringAsFixed(2)} km',
          };
        }
        _logger.w('No routes found in response');
        return null;
      } else {
        _logger.e('❌ Mapbox Directions API error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      _logger.e('❌ Error getting route: $e');
      return null;
    }
  }

  /// Legacy method for backward compatibility
  static Future<List<List<double>>?> getRoute(
      double startLat,
      double startLon,
      double endLat,
      double endLon,
      ) async {
    final routeData = await getDetailedRoute(startLat, startLon, endLat, endLon);
    return routeData?['coordinates'] as List<List<double>>?;
  }

  /// Calculate bounding box around a point for geocoding searches
  static Map<String, double> _calculateBoundingBox(
      double lat,
      double lon,
      double radiusKm,
      ) {
    const double earthRadius = 6371;
    final double latRad = lat * math.pi / 180;
    final double deltaLat = radiusKm / earthRadius;
    final double deltaLon = radiusKm / (earthRadius * math.cos(latRad));

    return {
      'minLat': lat - (deltaLat * 180 / math.pi),
      'maxLat': lat + (deltaLat * 180 / math.pi),
      'minLon': lon - (deltaLon * 180 / math.pi),
      'maxLon': lon + (deltaLon * 180 / math.pi),
    };
  }

  /// Calculate distance between two points using Haversine formula
  static double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371;
    final double dLat = (lat2 - lat1) * math.pi / 180;
    final double dLon = (lon2 - lon1) * math.pi / 180;
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  /// Remove duplicate facilities based on distance threshold
  static List<Facility> _removeDuplicates(List<Facility> facilities) {
    final List<Facility> unique = [];

    for (final facility in facilities) {
      bool isDuplicate = false;

      for (final existing in unique) {
        final distance = _calculateDistance(
          facility.lat,
          facility.lon,
          existing.lat,
          existing.lon,
        );

        final nameSimilar = _areSimilarNames(facility.name, existing.name);

        if (distance < AppConstants.duplicateDistanceThreshold || nameSimilar) {
          isDuplicate = true;
          break;
        }
      }

      if (!isDuplicate) {
        unique.add(facility);
      }
    }

    _logger.d('Removed ${facilities.length - unique.length} duplicate facilities');
    return unique;
  }

  /// Check if two facility names are similar
  static bool _areSimilarNames(String name1, String name2) {
    final clean1 = name1.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s]'), '').trim();
    final clean2 = name2.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s]'), '').trim();

    if (clean1.length < 3 || clean2.length < 3) return false;

    return clean1.contains(clean2) || clean2.contains(clean1) ||
        clean1.split(' ').any((word) => clean2.contains(word) && word.length > 2);
  }
}