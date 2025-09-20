import 'package:flutter/material.dart';
import '../../domain/station_model.dart';

/// Dialog for selecting a monitoring station
class StationSelectionDialog extends StatelessWidget {
  final Function(StationModel) onStationSelected;

  const StationSelectionDialog({
    super.key,
    required this.onStationSelected,
  });

  @override
  Widget build(BuildContext context) {
    final stations = StationList.getActiveStations();

    return AlertDialog(
      title: const Text('Select Monitoring Station'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: stations.length,
          itemBuilder: (context, index) {
            final station = stations[index];
            return _buildStationTile(context, station);
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Widget _buildStationTile(BuildContext context, StationModel station) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getStatusColor(station.getStatus(null)),
          child: const Icon(
            Icons.location_on,
            color: Colors.white,
          ),
        ),
        title: Text(
          station.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          station.location,
          style: TextStyle(
            color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.5),
        ),
        onTap: () => onStationSelected(station),
      ),
    );
  }

  Color _getStatusColor(StationStatus status) {
    switch (status) {
      case StationStatus.critical:
        return Colors.red;
      case StationStatus.warning:
        return Colors.orange;
      case StationStatus.normal:
        return Colors.green;
      case StationStatus.unknown:
      default:
        return Colors.grey;
    }
  }
}