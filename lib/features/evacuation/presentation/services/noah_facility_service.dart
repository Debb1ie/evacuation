import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:marikina_flood_forecast/core/constants.dart';
import '../models/critical_facility.dart';

/// Service for fetching critical facilities using Mapbox API (NOAH-style)
class NoahFacilityService {
  static const String _baseUrl = 'https://api.mapbox.com';
  static const String _tileQueryEndpoint = '/v4';

  static final Logger _logger = Logger();

  /// Default tilesets for NOAH critical facilities
  static const String _defaultTilesets = 'upri-noah.schools_tls,upri-noah.hospitals_tls,upri-noah.fire_station_tls,upri-noah.police_station_tls';

  /// Fetch critical facilities near a given location using Mapbox Tilequery API
  static Future<List<Facility>> getCriticalFacilities({
    required double lat,
    required double lon,
    double radiusMeters = 2000, // 2km default
    int limit = 25,
    String? tilesets,
    int maxRetries = 3,
  }) async {
    _logger.i('🏥 Fetching critical facilities near: $lat, $lon (radius: ${radiusMeters/1000}km)');

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        final tilesetString = tilesets ?? _defaultTilesets;
        final url = Uri.parse(
          '$_baseUrl$_tileQueryEndpoint/$tilesetString/tilequery/$lon,$lat.json'
              '?access_token=${AppConstants.mapboxToken}'
              '&radius=$radiusMeters'
              '&limit=$limit',
        );

        _logger.d('🌐 Tilequery API Request (Attempt $attempt): $url');
        
        final response = await http.get(url).timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            throw Exception('Request timeout after 10 seconds');
          },
        );

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final features = data['features'] as List<dynamic>? ?? [];

          _logger.d('📡 Tilequery API Response: ${features.length} features');

          final facilities = features.map((feature) {
            final props = feature['properties'] as Map<String, dynamic>? ?? {};
            final geom = feature['geometry'] as Map<String, dynamic>? ?? {};
            final coords = geom['coordinates'] as List<dynamic>? ?? [0.0, 0.0];

            final facilityLat = (coords[1] as num).toDouble();
            final facilityLon = (coords[0] as num).toDouble();

            // Calculate distance from search point
            final distance = _calculateDistance(lat, lon, facilityLat, facilityLon);

            // Extract facility information
            final name = props['name'] as String? ?? 'Unnamed Facility';
            final category = props['amenity'] as String? ?? 'facility';

            return Facility(
              name: name,
              lat: facilityLat,
              lon: facilityLon,
              distance: distance,
              type: _mapCategoryToType(category),
              address: props['address'] as String?,
              capacity: _getCapacityByCategory(category),
            );
          }).where((facility) {
            // Filter to only include facilities within the specified radius
            return facility.distance <= (radiusMeters / 1000);
          }).toList();

          // Sort by distance and limit to 5 nearest
          facilities.sort((a, b) => a.distance.compareTo(b.distance));
          final limitedFacilities = facilities.take(5).toList();

          _logger.i('✅ Found ${limitedFacilities.length} critical facilities within ${radiusMeters/1000}km');
          return limitedFacilities;

        } else {
          _logger.w('❌ Tilequery API error (Attempt $attempt): ${response.statusCode} - ${response.body}');
          if (attempt < maxRetries) {
            _logger.i('🔄 Retrying in ${attempt * 2} seconds...');
            await Future.delayed(Duration(seconds: attempt * 2));
            continue;
          }
          throw Exception('API returned status code ${response.statusCode}');
        }
      } catch (e) {
        _logger.e('❌ Error fetching critical facilities (Attempt $attempt): $e');
        if (attempt < maxRetries) {
          _logger.i('🔄 Retrying in ${attempt * 2} seconds...');
          await Future.delayed(Duration(seconds: attempt * 2));
          continue;
        }
        // If all retries failed, return empty list instead of throwing
        _logger.e('⛔ All $maxRetries attempts failed. Returning empty list.');
        return [];
      }
    }
    
    // This should never be reached, but just in case
    return [];
  }

  /// Map category to facility type
  static String _mapCategoryToType(String category) {
    final lowerCategory = category.toLowerCase();
    if (lowerCategory.contains('school')) return 'school';
    if (lowerCategory.contains('hospital')) return 'hospital';
    if (lowerCategory.contains('clinic')) return 'clinic';
    if (lowerCategory.contains('health')) return 'health';
    if (lowerCategory.contains('police')) return 'police';
    if (lowerCategory.contains('fire')) return 'fire';
    if (lowerCategory.contains('pharmacy')) return 'pharmacy';
    return 'facility';
  }

  /// Get capacity based on facility category
  static int _getCapacityByCategory(String category) {
    final lowerCategory = category.toLowerCase();
    if (lowerCategory.contains('school')) return 300;
    if (lowerCategory.contains('hospital')) return 200;
    if (lowerCategory.contains('clinic')) return 50;
    if (lowerCategory.contains('police')) return 25;
    if (lowerCategory.contains('fire')) return 25;
    if (lowerCategory.contains('pharmacy')) return 20;
    return 50; // default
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

  /// Get fallback facilities when API fails (using OpenStreetMap data)
  static List<Facility> getFallbackFacilities(double lat, double lon) {
    // This would be populated with known facilities in Marikina
    // For now, return empty list to force API usage
    return [];
  }
}