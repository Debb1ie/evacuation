import 'package:flutter/material.dart';
import 'package:marikina_flood_forecast/features/home/domain/entities/station_model.dart';

class StationSearchDelegate extends SearchDelegate<Station?> {
  final List<Station> allStations;

  StationSearchDelegate({required this.allStations});

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        // Close the search page and return 'null' (no selection)
        close(context, null);
      },
    );
  }

  // Actions for the right side of the search bar (e.g., a 'clear' button)
  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          if (query.isEmpty) {
            close(context, null);
          } else {
            query = '';
            showSuggestions(context); // Refresh the suggestions
          }
        },
      ),
    ];
  }

  // What to show when the user presses 'enter' or the search key
  // just show the same suggestions.
  @override
  Widget buildResults(BuildContext context) {
    return buildSuggestions(context);
  }

  // The main view: shows suggestions as the user types
  @override
  Widget buildSuggestions(BuildContext context) {
    // Filter the list of stations based on the user's query
    final List<Station> suggestions = allStations.where((station) {
      final stationName = station.name.toLowerCase();
      final input = query.toLowerCase();
      return stationName.contains(input);
    }).toList();

    return ListView.builder(
      itemCount: suggestions.length,
      itemBuilder: (context, index) {
        final station = suggestions[index];
        return ListTile(
          title: Text(station.name),
          onTap: () {
            // When a suggestion is tapped, close the search page and return the selected station as the result.
            close(context, station);
          },
        );
      },
    );
  }
}