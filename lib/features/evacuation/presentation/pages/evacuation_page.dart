import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;
import 'package:provider/provider.dart';
import 'package:flutter/scheduler.dart';
import '../models/critical_facility.dart';
import '../services/mapbox_service.dart';
import '../services/noah_facility_service.dart';
import '../services/mapbox_initialization_service.dart';
import 'dart:math' as math;
import 'package:marikina_flood_forecast/features/home/application/station_provider.dart';
import 'package:marikina_flood_forecast/features/home/domain/entities/station_model.dart';
import 'facilities_list_page.dart';

// Provider for shared state management between evacuation and facilities pages
class EvacuationStateProvider extends ChangeNotifier {
  String? _selectedStation;
  List<Facility>? _facilities;
  bool _isLoading = false;

  String? get selectedStation => _selectedStation;
  List<Facility>? get facilities => _facilities;
  bool get isLoading => _isLoading;

  void setSelectedStation(String? station) {
    _selectedStation = station;
    _safeNotify();
  }

  void setFacilities(List<Facility>? facilities) {
    _facilities = facilities;
    _safeNotify();
  }

  void setLoading(bool loading) {
    _isLoading = loading;
    _safeNotify();
  }

  void updateFacilitiesAndStation(List<Facility>? facilities, String? station) {
    _facilities = facilities;
    _selectedStation = station;
    _safeNotify();
  }

  void _safeNotify() {
    // Prevents "notify during build" exceptions by deferring notifications
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle ||
        SchedulerBinding.instance.schedulerPhase == SchedulerPhase.postFrameCallbacks) {
      notifyListeners();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
    }
  }
}

class EvacuationPage extends StatefulWidget {
  const EvacuationPage({super.key});

  @override
  State<EvacuationPage> createState() => _EvacuationPageState();
}

class _EvacuationPageState extends State<EvacuationPage> with TickerProviderStateMixin {
  geo.Position? _userPosition;
  Facility? _selectedFacility;
  List<List<double>>? _routePoints;
  String? _routeInfo;
  bool _isMapExpanded = false;
  bool _mapboxReady = false;

  mapbox.MapboxMap? _mapController;
  mapbox.CircleAnnotationManager? _annotationManager;
  mapbox.PolylineAnnotationManager? _polylineManager;
  bool _annotationsReady = false;
  bool _styleLoaded = false;

  late AnimationController _animationController;
  late Animation<double> _mapHeightAnimation;

  // Focus on the 5 main evacuation areas
  final List<String> _mainAreas = [
    'NANGKA',
    'TUMANA',
    'STO NINO',
    'SAN MATEO',
    'MONTALBAN',
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _mapHeightAnimation = Tween<double>(
      begin: 200.0,
      end: 400.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    // Delay the loading to ensure widget is fully initialized
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Ensure Mapbox is initialized before creating any MapWidget
      await MapboxInitializationService.ensureInitialized();
      if (mounted) {
        setState(() {
          _mapboxReady = true;
        });
      }
      await _loadAllAreaEvacuationCenters();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _annotationManager?.deleteAll();
    _polylineManager?.deleteAll();
    super.dispose();
  }

  Future<geo.Position?> _getUserLocation() async {
    // Check if location services are enabled
    bool serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Location services are disabled. Please enable them in settings.'),
            action: SnackBarAction(
              label: 'Settings',
              onPressed: () async {
                await geo.Geolocator.openLocationSettings();
              },
            ),
          ),
        );
      }
      return null;
    }

    // Check location permission
    geo.LocationPermission permission = await geo.Geolocator.checkPermission();

    if (permission == geo.LocationPermission.denied) {
      permission = await geo.Geolocator.requestPermission();
      if (permission == geo.LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Location permission denied'),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () async {
                  await geo.Geolocator.openAppSettings();
                },
              ),
            ),
          );
        }
        return null;
      }
    }

    if (permission == geo.LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Location permissions are permanently denied. Please enable them in app settings.'),
            action: SnackBarAction(
              label: 'Settings',
              onPressed: () async {
                await geo.Geolocator.openAppSettings();
              },
            ),
          ),
        );
      }
      return null;
    }

    // Get location with timeout
    try {
      return await geo.Geolocator.getCurrentPosition(
        desiredAccuracy: geo.LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      );
    } catch (e) {
      print('Error getting location: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to get location: $e')),
        );
      }
      return null;
    }
  }

  Future<void> _loadAllAreaEvacuationCenters() async {
    final evacuationProvider = context.read<EvacuationStateProvider>();
    evacuationProvider.setLoading(true);
    evacuationProvider.setFacilities(null);

    final List<Facility> allFacilities = [];

    try {
      // Always search from station centers for evacuation facilities (Marikina-specific)
      // This ensures we always use Philippine coordinates regardless of user location
      final stationProvider = context.read<StationProvider>();
      print('🔍 DEBUG: Loading evacuation centers from ${stationProvider.stations.length} stations');

      for (Station station in stationProvider.stations) {
        try {
          print('🔍 DEBUG: Searching facilities near ${station.name} Station (${station.latitude}, ${station.longitude})');

          final facilities = await NoahFacilityService.getCriticalFacilities(
            lat: station.latitude,
            lon: station.longitude,
            radiusMeters: 2000,
            limit: 25,
          );

          print('🔍 DEBUG: Found ${facilities.length} facilities near ${station.name} Station');

          final facilitiesWithStation = facilities.map((facility) =>
              Facility(
                name: '${facility.name} (${station.name})',
                lat: facility.lat,
                lon: facility.lon,
                distance: facility.distance,
                type: facility.type,
                address: '${facility.address ?? ''} - ${station.name} Station',
                capacity: facility.capacity,
              )
          ).toList();

          allFacilities.addAll(facilitiesWithStation);
        } catch (e) {
          print('Error loading critical facilities for ${station.name}: $e');
        }
      }

      // Also try to get user location for map markers and directions (but not for facility search)
      _userPosition ??= await _getUserLocation();

      // Remove duplicates and sort by distance
      final uniqueFacilities = _removeDuplicates(allFacilities);
      uniqueFacilities.sort((a, b) => a.distance.compareTo(b.distance));

      // Limit to 5 closest evacuation centers
      final limitedFacilities = uniqueFacilities.take(5).toList();

      evacuationProvider.setFacilities(limitedFacilities);
      evacuationProvider.setLoading(false);

      print('Loaded ${limitedFacilities.length} evacuation centers');

      // Initialize map with evacuation centers after loading
      if (_mapController != null && limitedFacilities.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          await _initializeMapMarkers();
        });
      }

    } catch (e) {
      evacuationProvider.setLoading(false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading evacuation centers: $e')),
        );
      }
    }
  }

  Future<void> _loadEvacuationCentersForArea(String area) async {
    final evacuationProvider = context.read<EvacuationStateProvider>();
    evacuationProvider.setLoading(true);
    evacuationProvider.setFacilities(null);

    final stationProvider = context.read<StationProvider>();
    final station = stationProvider.stations.firstWhere(
      (s) => s.name == area,
      orElse: () => stationProvider.stations.first,
    );

    try {
      final facilities = await NoahFacilityService.getCriticalFacilities(
        lat: station.latitude,
        lon: station.longitude,
        radiusMeters: 2000,
        limit: 25,
      );

      final facilitiesWithStation = facilities.map((facility) =>
          Facility(
            name: '${facility.name} (${station.name})',
            lat: facility.lat,
            lon: facility.lon,
            distance: facility.distance,
            type: facility.type,
            address: '${facility.address ?? ''} - ${station.name} Station',
            capacity: facility.capacity,
          )
      ).toList();

      evacuationProvider.updateFacilitiesAndStation(facilitiesWithStation, area);

      // Initialize map markers after loading
      if (_mapController != null && facilitiesWithStation.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          await _initializeMapMarkers();
        });
      }

      evacuationProvider.setLoading(false);
    } catch (e) {
      evacuationProvider.setLoading(false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading critical facilities: $e')),
        );
      }
    }
  }

  Future<void> _initializeMapMarkers() async {
    if (_mapController == null || _annotationManager == null || _polylineManager == null || !_mapboxReady || !_annotationsReady || !_styleLoaded) return;

    try {
      // Clear existing annotations
      await _annotationManager?.deleteAll();
      await _polylineManager?.deleteAll();

      // Add user location marker if available
      if (_userPosition != null) {
        final userAnnotation = mapbox.CircleAnnotationOptions(
          geometry: mapbox.Point(
              coordinates: mapbox.Position(_userPosition!.longitude, _userPosition!.latitude)
          ),
          circleColor: Colors.blue.value,
          circleRadius: 8.0,
          circleStrokeColor: Colors.white.value,
          circleStrokeWidth: 2.0,
        );
        await _annotationManager?.create(userAnnotation);
      }

      // Add selected station marker if available
      final evacuationProvider = context.read<EvacuationStateProvider>();
      if (evacuationProvider.selectedStation != null) {
        final stationProvider = context.read<StationProvider>();
        final selectedStation = stationProvider.stations.firstWhere(
          (s) => s.name == evacuationProvider.selectedStation,
          orElse: () => stationProvider.stations.first,
        );

        final stationAnnotation = mapbox.CircleAnnotationOptions(
          geometry: mapbox.Point(
              coordinates: mapbox.Position(selectedStation.longitude, selectedStation.latitude)
          ),
          circleColor: Colors.green.value,
          circleRadius: 12.0,
          circleStrokeColor: Colors.white.value,
          circleStrokeWidth: 3.0,
        );
        await _annotationManager?.create(stationAnnotation);
      }

      // Add critical facility markers with different colors by type
      final facilities = evacuationProvider.facilities;
      if (facilities != null && facilities.isNotEmpty) {
        for (final facility in facilities) {
          final markerColor = _getMarkerColorForFacilityType(facility.type);
          final facilityAnnotation = mapbox.CircleAnnotationOptions(
            geometry: mapbox.Point(
                coordinates: mapbox.Position(facility.lon, facility.lat)
            ),
            circleColor: markerColor.value,
            circleRadius: 10.0,
            circleStrokeColor: Colors.white.value,
            circleStrokeWidth: 2.0,
          );
          await _annotationManager?.create(facilityAnnotation);
        }
      }

      // Adjust camera to show all markers
      await _adjustCameraToShowAllMarkers();
    } catch (e) {
      print('Error initializing map markers: $e');
    }
  }

  Future<void> _adjustCameraToShowAllMarkers() async {
    if (_mapController == null) return;

    final evacuationProvider = context.read<EvacuationStateProvider>();
    final facilities = evacuationProvider.facilities;

    if (facilities == null || facilities.isEmpty) return;

    try {
      double minLat = facilities.first.lat;
      double maxLat = facilities.first.lat;
      double minLon = facilities.first.lon;
      double maxLon = facilities.first.lon;

      // Include user position in bounds calculation
      if (_userPosition != null) {
        minLat = math.min(minLat, _userPosition!.latitude);
        maxLat = math.max(maxLat, _userPosition!.latitude);
        minLon = math.min(minLon, _userPosition!.longitude);
        maxLon = math.max(maxLon, _userPosition!.longitude);
      }

      // Calculate bounds from all facilities
      for (final facility in facilities) {
        minLat = math.min(minLat, facility.lat);
        maxLat = math.max(maxLat, facility.lat);
        minLon = math.min(minLon, facility.lon);
        maxLon = math.max(maxLon, facility.lon);
      }

      // Add padding
      double latPadding = (maxLat - minLat) * 0.2;
      double lonPadding = (maxLon - minLon) * 0.2;

      // Ensure minimum padding
      if (latPadding < 0.01) latPadding = 0.01;
      if (lonPadding < 0.01) lonPadding = 0.01;

      final bounds = mapbox.CoordinateBounds(
        southwest: mapbox.Point(
            coordinates: mapbox.Position(minLon - lonPadding, minLat - latPadding)
        ),
        northeast: mapbox.Point(
            coordinates: mapbox.Position(maxLon + lonPadding, maxLat + latPadding)
        ),
        infiniteBounds: false,
      );

      // Calculate center and appropriate zoom
      final centerLat = (minLat + maxLat) / 2;
      final centerLon = (minLon + maxLon) / 2;

      final cameraOptions = mapbox.CameraOptions(
        center: mapbox.Point(
            coordinates: mapbox.Position(centerLon, centerLat)
        ),
        zoom: 13.0, // Adjusted zoom for better view
      );

      final animationOptions = mapbox.MapAnimationOptions(duration: 1000);
      await _mapController?.easeTo(cameraOptions, animationOptions);
    } catch (e) {
      print('Error adjusting camera: $e');
    }
  }

  List<Facility> _removeDuplicates(List<Facility> facilities) {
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
        if (distance < 0.1) {
          isDuplicate = true;
          break;
        }
      }
      if (!isDuplicate) {
        unique.add(facility);
      }
    }
    return unique;
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371;
    final double dLat = _degreesToRadians(lat2 - lat1);
    final double dLon = _degreesToRadians(lon2 - lon1);
    final double a =
        (math.sin(dLat / 2) * math.sin(dLat / 2)) +
            math.cos(_degreesToRadians(lat1)) * math.cos(_degreesToRadians(lat2)) *
                (math.sin(dLon / 2) * math.sin(dLon / 2));
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  double _degreesToRadians(double degrees) {
    return degrees * (math.pi / 180);
  }

  /// Get marker color based on facility type
  Color _getMarkerColorForFacilityType(String type) {
    switch (type.toLowerCase()) {
      case 'hospital':
      case 'clinic':
      case 'health':
        return Colors.red; // Red for medical facilities
      case 'school':
        return Colors.blue; // Blue for schools
      case 'police':
        return Colors.purple; // Purple for police stations
      case 'fire':
        return Colors.orange; // Orange for fire stations
      case 'pharmacy':
        return Colors.green; // Green for pharmacies
      default:
        return Colors.grey; // Grey for other facilities
    }
  }

  Future<void> _showDirectionsInMap(Facility facility) async {
    _userPosition ??= await _getUserLocation();
    if (_userPosition == null) return;

    final evacuationProvider = context.read<EvacuationStateProvider>();
    evacuationProvider.setLoading(true);

    try {
      final routeData = await MapboxService.getDetailedRoute(
        _userPosition!.latitude,
        _userPosition!.longitude,
        facility.lat,
        facility.lon,
      );

      if (routeData != null) {
        _routePoints = routeData['coordinates'] as List<List<double>>?;
        _routeInfo = '${routeData['distance_formatted']} • ${routeData['duration_formatted']}';

        setState(() {
          _selectedFacility = facility;
        });

        evacuationProvider.setLoading(false);

        await _updateMapWithRoute();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Route found: $_routeInfo'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );
        }
      } else {
        evacuationProvider.setLoading(false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not find route to ${facility.name}')),
          );
        }
      }
    } catch (e) {
      evacuationProvider.setLoading(false);
      print('Error fetching route: $e');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error fetching route: $e')));
      }
    }
  }

  Future<void> _updateMapWithRoute() async {
    if (_mapController == null || _userPosition == null || _selectedFacility == null || _annotationManager == null || _polylineManager == null || !_styleLoaded) {
      return;
    }

    try {
      await _annotationManager?.deleteAll();
      await _polylineManager?.deleteAll();

      final userAnnotation = mapbox.CircleAnnotationOptions(
        geometry: mapbox.Point(
            coordinates: mapbox.Position(_userPosition!.longitude, _userPosition!.latitude)),
        circleColor: Colors.blue.value,
        circleRadius: 8.0,
        circleStrokeColor: Colors.white.value,
        circleStrokeWidth: 2.0,
      );
      await _annotationManager?.create(userAnnotation);

      final facilityAnnotation = mapbox.CircleAnnotationOptions(
        geometry: mapbox.Point(
            coordinates: mapbox.Position(_selectedFacility!.lon, _selectedFacility!.lat)),
        circleColor: Colors.red.value,
        circleRadius: 12.0,
        circleStrokeColor: Colors.white.value,
        circleStrokeWidth: 3.0,
      );
      await _annotationManager?.create(facilityAnnotation);

      if (_routePoints != null && _routePoints!.isNotEmpty) {
        final coordinates =
        _routePoints!.map((point) => mapbox.Position(point[0], point[1])).toList();
        final lineString = mapbox.LineString(coordinates: coordinates);

        final polylineAnnotation = mapbox.PolylineAnnotationOptions(
          geometry: lineString,
          lineColor: Colors.blue.value,
          lineWidth: 5.0,
          lineOpacity: 0.8,
        );
        await _polylineManager?.create(polylineAnnotation);
      }

      final bounds = _calculateBounds();
      await _setCameraToBounds(bounds);
    } catch (e) {
      print('Error updating map: $e');
    }
  }

  mapbox.CoordinateBounds _calculateBounds() {
    double minLat = math.min(_userPosition!.latitude, _selectedFacility!.lat);
    double maxLat = math.max(_userPosition!.latitude, _selectedFacility!.lat);
    double minLon = math.min(_userPosition!.longitude, _selectedFacility!.lon);
    double maxLon = math.max(_userPosition!.longitude, _selectedFacility!.lon);

    double latPadding = (maxLat - minLat) * 0.3;
    double lonPadding = (maxLon - minLon) * 0.3;

    if (latPadding == 0) latPadding = 0.01;
    if (lonPadding == 0) lonPadding = 0.01;

    return mapbox.CoordinateBounds(
      southwest: mapbox.Point(
          coordinates: mapbox.Position(minLon - lonPadding, minLat - latPadding)),
      northeast: mapbox.Point(
          coordinates: mapbox.Position(maxLon + lonPadding, maxLat + latPadding)),
      infiniteBounds: false,
    );
  }

  Future<void> _setCameraToBounds(mapbox.CoordinateBounds bounds) async {
    try {
      final cameraOptions = mapbox.CameraOptions(
        center: mapbox.Point(
          coordinates: mapbox.Position(
            (bounds.southwest.coordinates.lng + bounds.northeast.coordinates.lng) / 2,
            (bounds.southwest.coordinates.lat + bounds.northeast.coordinates.lat) / 2,
          ),
        ),
        zoom: 14.0,
      );

      final animationOptions = mapbox.MapAnimationOptions(
        duration: 1500,
      );

      await _mapController?.easeTo(cameraOptions, animationOptions);
    } catch (e) {
      print('Error setting camera bounds: $e');
    }
  }

  Widget _buildEmbeddedMap() {

    return Container(
      height: 280.0,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.none,
        child: Stack(
          children: [
            if (_mapboxReady)
              Container(
                width: double.infinity,
                height: double.infinity,
                child: mapbox.MapWidget(
                  key: const ValueKey('evacuation_map'),
                  // ResourceOptions is not available on this plugin version; token is set via MapboxInitializationService.ensureInitialized()
                  styleUri: 'mapbox://styles/mapbox/streets-v12',
                  cameraOptions: mapbox.CameraOptions(
                    center: mapbox.Point(
                      coordinates: mapbox.Position(121.1028, 14.6507),
                    ),
                    zoom: 12.0,
                  ),
                  onMapCreated: (mapbox.MapboxMap controller) async {
                    print('Map created - controller received');
                    _mapController = controller;
                  },
                  onStyleLoadedListener: (mapbox.StyleLoadedEventData event) async {
                    print('Mapbox style loaded');
                    try {
                      final controller = _mapController;
                      if (controller == null) return;
    
                      _annotationManager ??= await controller.annotations.createCircleAnnotationManager();
                      _polylineManager ??= await controller.annotations.createPolylineAnnotationManager();
    
                      print('Annotation managers created successfully');
    
                      _styleLoaded = true;
                      _annotationsReady = true;
    
                      // Diagnostic: force camera to Marikina center and zoom to ensure tiles load
                      try {
                        final diagnosticCamera = mapbox.CameraOptions(
                          center: mapbox.Point(coordinates: mapbox.Position(121.1028, 14.6507)),
                          zoom: 13.5,
                        );
                        await controller.easeTo(diagnosticCamera, mapbox.MapAnimationOptions(duration: 700));
                        print('Camera moved to diagnostic center (Marikina)');
                      } catch (e) {
                        print('Error moving camera for diagnostics: $e');
                      }
    
                      // Diagnostic: add a temporary test marker (circle) at a known Marikina coordinate
                      try {
                        final testAnnotation = mapbox.CircleAnnotationOptions(
                          geometry: mapbox.Point(coordinates: mapbox.Position(121.109245, 14.672857)),
                          circleColor: Colors.blue.value,
                          circleRadius: 14.0,
                          circleStrokeColor: Colors.white.value,
                          circleStrokeWidth: 3.0,
                        );
                        final created = await _annotationManager?.create(testAnnotation);
                        print('Diagnostic test annotation created: $created');
                      } catch (e) {
                        print('Error creating diagnostic annotation: $e');
                      }
    
                      // Initialize with existing facilities if available
                      final evacuationProvider = context.read<EvacuationStateProvider>();
                      if (evacuationProvider.facilities != null && evacuationProvider.facilities!.isNotEmpty) {
                        WidgetsBinding.instance.addPostFrameCallback((_) async {
                          await _initializeMapMarkers();
                        });
                      }
                    } catch (e) {
                      print('Error after style loaded: $e');
                    }
                  },
                ),
              )
            else
              Container(
                width: double.infinity,
                height: double.infinity,
                color: Colors.black12,
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),

            // Map title overlay
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Evacuation Map',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

            // Removed expand/collapse button to keep map height fixed and avoid layout overflows

            // Location permission warning
            if (_userPosition == null)
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.location_off, color: Colors.white, size: 16),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Location access needed for directions',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Route information overlay
            if (_selectedFacility != null && _userPosition != null)
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.85),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.emergency, color: Colors.red, size: 16),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Route to: ${_selectedFacility!.name}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Distance: ${_selectedFacility!.distance.toStringAsFixed(2)} km',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          if (_routeInfo != null)
                            Text(
                              _routeInfo!,
                              style: const TextStyle(
                                color: Colors.green,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFacilitiesList() {
    return Consumer<EvacuationStateProvider>(
      builder: (context, evacuationProvider, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;

        if (evacuationProvider.isLoading) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                ),
                const SizedBox(height: 16),
                Text(
                  'Loading critical facilities...',
                  style: TextStyle(
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Searching within 2km from ${evacuationProvider.selectedStation ?? "selected station"}',
                  style: TextStyle(
                    color: isDark ? Colors.grey[500] : Colors.grey[500],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          );
        }

        if (evacuationProvider.facilities == null || evacuationProvider.facilities!.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.emergency_share,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No critical facilities found',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Try selecting a different station',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.grey[500] : Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    Icons.emergency_share,
                    color: Colors.red,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Found ${evacuationProvider.facilities!.length} critical facilities',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  Spacer(),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      evacuationProvider.selectedStation ?? 'Unknown',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 16),
                itemCount: evacuationProvider.facilities!.length,
                itemBuilder: (context, index) {
                  return _buildFacilityCard(evacuationProvider.facilities![index]);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFacilityCard(Facility facility) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[850] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _getMarkerColorForFacilityType(facility.type).withOpacity(0.3), width: 1),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black26 : Colors.grey.withOpacity(0.1),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: isDark ? Colors.grey[800] : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Icon(_getIconForFacilityType(facility.type), color: _getMarkerColorForFacilityType(facility.type)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      facility.name,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Distance: ${facility.distance.toStringAsFixed(2)} km away',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Address: ${facility.address ?? 'Address not available'}',
                    style: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
                  ),
                  SizedBox(height: 12),
                  Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.people, color: Colors.red, size: 16),
                        SizedBox(width: 8),
                        Text(
                          'Capacity: ${facility.capacity} people',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Close',
                    style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _showDirectionsInMap(facility);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  icon: Icon(Icons.directions, size: 18),
                  label: Text('Get Directions'),
                ),
              ],
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _getIconForFacilityType(facility.type),
                  color: _getMarkerColorForFacilityType(facility.type),
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      facility.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      softWrap: true,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                        SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${facility.distance.toStringAsFixed(2)} km away',
                            style: TextStyle(
                              fontSize: 14,
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Spacer(),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          constraints: BoxConstraints(maxWidth: 80),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            facility.type.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _getMarkerColorForFacilityType(facility.type),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIconForFacilityType(String type) {
    switch (type.toLowerCase()) {
      case 'hospital':
      case 'clinic':
      case 'health':
        return Icons.local_hospital;
      case 'school':
        return Icons.school;
      case 'police':
        return Icons.local_police;
      case 'fire':
        return Icons.local_fire_department;
      case 'pharmacy':
        return Icons.local_pharmacy;
      default:
        return Icons.business;
    }
  }


  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Critical Facilities',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color(0xFF4CAF50),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location, color: Colors.white),
            onPressed: () async {
              final position = await _getUserLocation();
              if (position != null) {
                setState(() {
                  _userPosition = position;
                });
                _loadAllAreaEvacuationCenters();
              }
            },
            tooltip: 'Get my location',
          ),
          IconButton(
            icon: const Icon(Icons.list, color: Colors.white),
            onPressed: () {
              final evac = context.read<EvacuationStateProvider>();
              final snapshotFacilities = evac.facilities;
              final snapshotStation = evac.selectedStation;
              final snapshotLoading = evac.isLoading;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FacilitiesListPage(
                      facilities: snapshotFacilities,
                      selectedArea: snapshotStation,
                      isLoading: snapshotLoading,
                    ),
                  ),
                );
              });
            },
            tooltip: 'View Full Facilities List',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF4CAF50),
                  const Color(0xFF388E3C),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Emergency Critical Facilities',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Nearest 5 centers within 2km from selected station',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    children: [
                      // Station Selection Dropdown
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Icon(
                                Icons.emergency_share,
                                color: Colors.red,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Consumer<EvacuationStateProvider>(
                                  builder: (context, evacuationProvider, child) {
                                    return Consumer<StationProvider>(
                                      builder: (context, stationProvider, child) {
                                        return DropdownButton<String>(
                                          value: evacuationProvider.selectedStation,
                                          hint: Text(
                                            'Select a Station',
                                            style: TextStyle(
                                              color: Colors.grey[600],
                                              fontWeight: FontWeight.w500,
                                              fontSize: 14,
                                            ),
                                          ),
                                          isExpanded: true,
                                          underline: Container(),
                                          icon: Icon(
                                            Icons.keyboard_arrow_down,
                                            color: Colors.black87,
                                          ),
                                          items: stationProvider.stations.map((Station station) {
                                            return DropdownMenuItem<String>(
                                              value: station.name,
                                              child: Text(
                                                '${station.name} Station',
                                                style: TextStyle(
                                                  color: Colors.black87,
                                                  fontWeight: FontWeight.w500,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                          onChanged: (String? newValue) {
                                            if (newValue != null) {
                                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                                context.read<EvacuationStateProvider>().setSelectedStation(newValue);
                                                _loadEvacuationCentersForArea(newValue);
                                              });
                                            }
                                          },
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              color: isDark ? Colors.black : Colors.grey[50],
              child: Column(
                children: [
                  // Map
                  _buildEmbeddedMap(),
                  // Facilities List (shown when station is selected)
                  if (context.watch<EvacuationStateProvider>().selectedStation != null &&
                      context.watch<EvacuationStateProvider>().facilities != null)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.grey[850] : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: _buildFacilitiesList(),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

}