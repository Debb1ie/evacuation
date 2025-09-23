import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';

import 'package:marikina_flood_forecast/features/home/application/station_provider.dart';
import 'package:marikina_flood_forecast/features/evacuation/presentation/pages/evacuation_page.dart';
import '../models/critical_facility.dart';

class FacilityCard extends StatelessWidget {
  final Facility facility;
  final VoidCallback? onTap;

  const FacilityCard({
    super.key,
    required this.facility,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: isDark ? Colors.grey[850] : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Facility Type Icon
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _getFacilityColor(facility.type).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getFacilityIconData(facility.type),
                    color: _getFacilityColor(facility.type),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),

                // Facility Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        facility.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (facility.address != null &&
                          facility.address!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          facility.address!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark ? Colors.grey[400] : Colors.grey[700],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.location_on,
                              size: 16, color: Colors.green),
                          const SizedBox(width: 4),
                          Text(
                            facility.formattedDistance,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.green,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Tags Row
            Row(
              children: [
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    facility.formattedType.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.blue,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.people,
                          size: 12, color: Colors.orange),
                      const SizedBox(width: 2),
                      Text(
                        '${facility.capacity}',
                        style: const TextStyle(
                          color: Colors.orange,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Action Buttons
            Row(
              children: [
                // Directions Button (always visible)
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: () => _openDirections(context, facility),
                    icon: const Icon(Icons.directions, size: 18),
                    label: const Text('Directions'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Details Button
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _showFacilityDetails(context, facility);
                    },
                    icon: const Icon(Icons.info_outline, size: 18),
                    label: const Text('Details'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                      isDark ? Colors.white70 : Colors.black87,
                      side: BorderSide(
                          color: isDark ? Colors.white70 : Colors.black87),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showFacilityDetails(BuildContext context, Facility facility) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            runSpacing: 12,
            children: [
              Text(
                facility.name,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              if (facility.address != null && facility.address!.isNotEmpty)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on,
                        size: 18, color: Colors.red),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(
                          facility.address!,
                          style: TextStyle(
                              color: isDark ? Colors.grey[300] : Colors.black),
                        )),
                  ],
                ),
              Row(
                children: [
                  const Icon(Icons.people, size: 18, color: Colors.orange),
                  const SizedBox(width: 6),
                  Text('Capacity: ${facility.capacity}',
                      style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black)),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _openDirections(context, facility),
                icon: const Icon(Icons.directions),
                label: const Text("Get Directions"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openDirections(BuildContext context, Facility facility) async {
    try {
      final evac = context.read<EvacuationStateProvider>();
      final stationName = evac.selectedStation;
      if (stationName == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Select a station first')),
        );
        return;
      }

      final stationProvider = context.read<StationProvider>();
      final station = stationProvider.stations.firstWhere(
            (s) => s.name == stationName,
        orElse: () => stationProvider.stations.first,
      );

      // Navigate to a map page showing route
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DirectionsMapPage(
            origin: LatLng(station.latitude, station.longitude),
            destination: LatLng(facility.lat, facility.lon),
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to open directions: $e')),
      );
    }
  }

  Color _getFacilityColor(String type) {
    switch (type.toLowerCase()) {
      case 'hospital':
        return Colors.red;
      case 'clinic':
      case 'health':
        return Colors.green;
      case 'school':
        return Colors.blue;
      case 'police':
        return Colors.indigo;
      case 'fire':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getFacilityIconData(String type) {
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
      default:
        return Icons.business;
    }
  }
}

// A separate page that shows Google Maps with route
class DirectionsMapPage extends StatefulWidget {
  final LatLng origin;
  final LatLng destination;

  const DirectionsMapPage(
      {super.key, required this.origin, required this.destination});

  @override
  State<DirectionsMapPage> createState() => _DirectionsMapPageState();
}

class _DirectionsMapPageState extends State<DirectionsMapPage> {
  GoogleMapController? _mapController;
  final Set<Polyline> _polylines = {};
  final Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _addMarkers();
    _createRoute();
  }

  void _addMarkers() {
    _markers.add(
      Marker(markerId: const MarkerId('origin'), position: widget.origin),
    );
    _markers.add(
      Marker(markerId: const MarkerId('dest'), position: widget.destination),
    );
  }

  Future<void> _createRoute() async {
    final polylinePoints = PolylinePoints();
    const apiKey = "YOUR_GOOGLE_MAPS_API_KEY"; // replace with your actual key

    final result = await polylinePoints.getRouteBetweenCoordinates(
      request: PolylineRequest(
        origin: PointLatLng(widget.origin.latitude, widget.origin.longitude),
        destination: PointLatLng(widget.destination.latitude, widget.destination.longitude),
        mode: TravelMode.driving,
      ),
    );


    if (result.points.isNotEmpty) {
      final coords = result.points
          .map((p) => LatLng(p.latitude, p.longitude))
          .toList();

      setState(() {
        _polylines.add(
          Polyline(
            polylineId: const PolylineId("route"),
            width: 6,
            color: Colors.blue,
            points: coords,
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Directions"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: GoogleMap(
        initialCameraPosition:
        CameraPosition(target: widget.origin, zoom: 13),
        markers: _markers,
        polylines: _polylines,
        onMapCreated: (controller) => _mapController = controller,
        myLocationEnabled: true,
      ),
    );
  }
}