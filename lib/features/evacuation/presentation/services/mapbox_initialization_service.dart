import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;
import 'package:marikina_flood_forecast/core/constants.dart';
import 'package:logger/logger.dart';

/// Service to initialize Mapbox properly before creating map widgets
class MapboxInitializationService {
  static final Logger _logger = Logger();
  static bool _isInitialized = false;

  /// Initialize Mapbox with the access token
  static Future<void> initialize() async {
    if (_isInitialized) {
      _logger.d('Mapbox already initialized');
      return;
    }

    try {
      _logger.i('🔧 Initializing Mapbox with token...');

      // Set the access token for Mapbox
      await mapbox.MapboxOptions.setAccessToken(AppConstants.mapboxToken);

      _isInitialized = true;
      _logger.i('✅ Mapbox initialized successfully');
    } catch (e) {
      _logger.e('❌ Failed to initialize Mapbox: $e');
      throw Exception('Failed to initialize Mapbox: $e');
    }
  }

  /// Check if Mapbox is initialized
  static bool get isInitialized => _isInitialized;

  /// Ensure Mapbox is initialized (call this before creating any map widgets)
  static Future<void> ensureInitialized() async {
    if (!_isInitialized) {
      await initialize();
    }
  }
}