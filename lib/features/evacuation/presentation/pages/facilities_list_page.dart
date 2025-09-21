import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/scheduler.dart';
import 'dart:math' as math;
import '../models/critical_facility.dart';
import '../services/noah_facility_service.dart';
import 'package:marikina_flood_forecast/features/home/application/station_provider.dart';
import 'package:marikina_flood_forecast/features/home/domain/entities/station_model.dart';
import 'evacuation_page.dart';
import 'package:marikina_flood_forecast/features/evacuation/presentation/utils/maps_directions.dart';

class FacilitiesListPage extends StatefulWidget {
  final List<Facility>? facilities;
  final String? selectedArea;
  final bool isLoading;

  const FacilitiesListPage({
    super.key,
    this.facilities,
    this.selectedArea,
    this.isLoading = false,
  });

  @override
  State<FacilitiesListPage> createState() => _FacilitiesListPageState();
}

class _FacilitiesListPageState extends State<FacilitiesListPage> {
  @override
  void initState() {
    super.initState();
    // Defer provider updates to avoid notifyListeners during route build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final evacuationProvider = context.read<EvacuationStateProvider>();
      if (widget.selectedArea != null) {
        evacuationProvider.setSelectedStation(widget.selectedArea);
      }
      if (widget.facilities != null) {
        evacuationProvider.setFacilities(widget.facilities);
      }
      evacuationProvider.setLoading(widget.isLoading);
    });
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
                  onPressed: () async {
                    Navigator.pop(context);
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

                      await MapsDirectionsLauncher.open(
                        originLat: station.latitude,
                        originLon: station.longitude,
                        destLat: facility.lat,
                        destLon: facility.lon,
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Unable to open directions: $e')),
                      );
                    }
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

  Color _getMarkerColorForFacilityType(String type) {
    switch (type.toLowerCase()) {
      case 'hospital':
      case 'clinic':
      case 'health':
        return Colors.red;
      case 'school':
        return Colors.blue;
      case 'police':
        return Colors.purple;
      case 'fire':
        return Colors.orange;
      case 'pharmacy':
        return Colors.green;
      default:
        return Colors.grey;
    }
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
            icon: const Icon(Icons.map, color: Colors.white),
            onPressed: () {
              Navigator.pop(context); // Go back to map
            },
            tooltip: 'Back to Map',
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
                      GestureDetector(
                        onTap: () {
                          // Show station selection dialog
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text('Select Station'),
                              content: Container(
                                width: double.maxFinite,
                                constraints: BoxConstraints(maxHeight: 300),
                                child: ListView.builder(
                                  shrinkWrap: true,
                                  itemCount: context.read<StationProvider>().stations.length,
                                  itemBuilder: (context, index) {
                                    final station = context.read<StationProvider>().stations[index];
                                    return ListTile(
                                      leading: Icon(Icons.emergency, color: Colors.red),
                                      title: Text('${station.name} Station'),
                                      onTap: () {
                                        Navigator.pop(context);
                                        _loadEvacuationCentersForArea(station.name);
                                      },
                                    );
                                  },
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: Text('Cancel'),
                                ),
                              ],
                            ),
                          );
                        },
                        child: Container(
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
                                        items: context.read<StationProvider>().stations.map((Station station) {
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
                                              final evac = context.read<EvacuationStateProvider>();
                                              evac.setSelectedStation(newValue);
                                              _loadEvacuationCentersForArea(newValue);
                                            });
                                          }
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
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
              child: _buildFacilitiesList(),
            ),
          ),
        ],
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
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (evacuationProvider.selectedStation != null) {
                        _loadEvacuationCentersForArea(evacuationProvider.selectedStation!);
                      }
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh Search'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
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
                  if (evacuationProvider.selectedStation != null)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        evacuationProvider.selectedStation!,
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
}