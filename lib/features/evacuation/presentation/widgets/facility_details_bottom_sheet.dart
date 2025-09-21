import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:marikina_flood_forecast/features/home/application/station_provider.dart';
import 'package:marikina_flood_forecast/features/evacuation/presentation/pages/evacuation_page.dart';
import 'package:marikina_flood_forecast/features/evacuation/presentation/utils/maps_directions.dart';
import '../models/critical_facility.dart';

class FacilityDetailsSheet {
  static void show(
      BuildContext context,
      Facility facility, {
        VoidCallback? onDirectionsTap,
      }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final theme = Theme.of(context);

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Facility Name
              Text(
                facility.name,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),

              // Facility Address
              if (facility.address != null && facility.address!.isNotEmpty)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on, size: 18, color: Colors.red),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        facility.address!,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 12),

              // Capacity
              Row(
                children: [
                  const Icon(Icons.people, size: 18, color: Colors.orange),
                  const SizedBox(width: 6),
                  Text(
                    'Capacity: ${facility.capacity}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Directions Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onDirectionsTap ?? () async {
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
              ),

              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }
}
