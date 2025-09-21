import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/critical_facility.dart';

class NoahFacilityService {
  static const String _baseUrl = "https://api.mapbox.com/v4";
  static const String _tilesets = "upri-noah.schools_tls,upri-noah.hospitals_tls,upri-noah.fire_station_tls,upri-noah.police_station_tls";
  static String? _mapboxToken = dotenv.env['MAPBOX_TOKEN'];

  /// Fetches critical facilities within a specified radius using the NOAH Mapbox Tilequery API.
  static Future<List<Facility>> fetchFacilities(double lat, double lon, {int radiusMeters = 2000, int limit = 25}) async {
    if (_mapboxToken == null || _mapboxToken!.isEmpty) {
      throw Exception("Mapbox token is missing or invalid. Please set MAPBOX_TOKEN in .env.");
    }

    final url = "$_baseUrl/$_tilesets/tilequery/$lon,$lat.json?radius=$radiusMeters&limit=$limit&access_token=$_mapboxToken";
    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final List<Facility> facilities = _parseFacilities(data, lat, lon);
        facilities.sort((a, b) => a.distance.compareTo(b.distance));
        return facilities.take(limit).toList();
      } else {
        throw Exception("Failed to load facilities: ${response.statusCode} - ${response.body}");
      }
    } catch (e) {
      throw Exception("Error fetching facilities: $e");
    }
  }

  /// Parses the Mapbox Tilequery API response into a list of Facility objects.
  static List<Facility> _parseFacilities(Map<String, dynamic> data, double userLat, double userLon) {
    final List<Facility> facilities = [];
    final features = data['features'] as List<dynamic>? ?? [];

    for (var feature in features) {
      final props = feature['properties'] as Map<String, dynamic>? ?? {};
      final geom = feature['geometry'] as Map<String, dynamic>? ?? {};
      final coords = geom['coordinates'] as List<dynamic>? ?? [0.0, 0.0];
      final name = props['name'] as String? ?? "(unnamed)";
      final category = props['amenity'] as String? ?? "facility";
      final distM = props['tilequery']?['distance'] as num? ?? 0.0;
      final distanceKm = distM / 1000.0;

      facilities.add(Facility(
        name: name,
        lat: (coords[1] as num).toDouble(),
        lon: (coords[0] as num).toDouble(),
        distance: distanceKm,
        type: _mapCategoryToType(category),
        address: props['address'] as String? ?? name,
        capacity: _getCapacityByType(_mapCategoryToType(category)),
      ));
    }

    return facilities;
  }

  /// Maps NOAH category to a standardized facility type.
  static String _mapCategoryToType(String category) {
    switch (category.toLowerCase()) {
      case 'hospital':
      case 'medical':
        return 'hospital';
      case 'clinic':
        return 'clinic';
      case 'school':
      case 'education':
        return 'school';
      case 'fire_station':
      case 'emergency':
        return 'fire';
      case 'police':
      case 'law_enforcement':
        return 'police';
      default:
        return 'facility';
    }
  }

  /// Gets default capacity based on facility type.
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
}