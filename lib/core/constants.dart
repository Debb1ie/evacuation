// constants.dart

// Supabase Configuration
const String supabaseUrl = 'https://kvhekrcpandgecqinwhv.supabase.co';
const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imt2aGVrcmNwYW5kZ2VjcWlud2h2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTc0MzMxODAsImV4cCI6MjA3MzAwOTE4MH0.pgEMc5o-yahFGFRuOsygU5nD6Jak5dx6VKsyCFXnSdM';

// App Constants
class AppConstants {
  // MapBox Configuration
  static const String mapboxToken = 'pk.eyJ1IjoidXByaS1ub2FoIiwiYSI6ImNsZXc1am1hbzBkZ3Yzc280dHVrdHFpZ2MifQ.J13CArZfpEsGLzxXGOJQ7w';
  static const String mapboxBaseUrl = 'https://api.mapbox.com/geocoding/v5/mapbox.places';
  static const String mapboxSearchEndpoint = 'https://api.mapbox.com/search/searchbox/v1/forward';

  // Default search radius in meters (2km as requested)
  static const double defaultSearchRadius = 2000;

  // Critical facility types to search for
  static const List<String> facilityTypes = [
    'hospital',
    'clinic',
    'health center',
    'school',
    'police station',
    'fire station',
    'emergency',
    'medical center',
    'health',
    'police',
    'fire',
  ];

  // Predefined evacuation areas in Marikina (5 areas as requested)
  static const List<String> evacuationAreas = [
    'NANGKA',
    'TUMANA',
    'SAN MATEO',
    'MONTALBAN',
    'STO NINO',
  ];

  // Marikina City bounds (approximate)
  static const double marikinaCityLatMin = 14.6;
  static const double marikinaCityLatMax = 14.7;
  static const double marikinaCityLonMin = 121.08;
  static const double marikinaCityLonMax = 121.15;

  // FIXED: Real coordinates for Marikina City areas
  static const Map<String, Map<String, double>> areaCoordinates = {
    'NANGKA': {'lat': 14.672857, 'lon': 121.109245},
    'TUMANA': {'lat': 14.640, 'lon': 121.090}, // South-west Marikina
    'SAN MATEO': {'lat': 14.670, 'lon': 121.120}, // Central-east Marikina
    'MONTALBAN': {'lat': 14.690, 'lon': 121.110}, // North Marikina
    'STO NINO': {'lat': 14.650, 'lon': 121.100}, // Central-west Marikina
  };

  // Facility type mapping for display icons and labels
  static const Map<String, String> facilityTypeDisplay = {
    'hospital': '🏥 Hospital',
    'clinic': '🏥 Clinic',
    'health center': '🏥 Health Center',
    'medical center': '🏥 Medical Center',
    'school': '🏫 School',
    'police station': '🚓 Police Station',
    'police': '🚓 Police Station',
    'fire station': '🚒 Fire Station',
    'fire': '🚒 Fire Station',
    'emergency': '🚨 Emergency',
    'health': '🏥 Health Facility',
  };

  // Distance formatting constants
  static const double distanceThresholdMeters = 1000.0; // 1km threshold for m vs km display
  static const int distancePrecisionMeters = 10; // Round meters to nearest 10
  static const int distancePrecisionKm = 2; // 2 decimal places for km

  // UI Constants (using simple numeric values instead of EdgeInsets)
  static const double cardElevation = 2.0;
  static const double cardBorderRadius = 12.0;
  static const double cardPaddingAll = 16.0;
  static const double listPaddingBottom = 16.0;
  static const double containerPaddingAll = 16.0;
  static const double horizontalPadding = 16.0;
  static const double verticalSmallPadding = 8.0;
  static const double verticalMediumPadding = 16.0;
  static const double iconSizeSmall = 16.0;
  static const double iconSizeMedium = 20.0;

  // Search limits
  static const int maxSearchResultsPerType = 10;
  static const int maxTotalFacilities = 50; // Prevent overwhelming the UI

  // Location settings
  static const int locationTimeoutSeconds = 10;
  static const int locationAccuracy = 1; // Use LocationAccuracy.high equivalent

  // Distance duplicate threshold (in km)
  static const double duplicateDistanceThreshold = 0.1;

  // Spacing constants
  static const double smallSpacing = 4.0;
  static const double mediumSpacing = 8.0;
  static const double largeSpacing = 12.0;
  static const double extraLargeSpacing = 16.0;

  // Color opacity constants
  static const double opacityLow = 0.1;
  static const double opacityMedium = 0.7;
  static const double opacityHigh = 0.9;
}