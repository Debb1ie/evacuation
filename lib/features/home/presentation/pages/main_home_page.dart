import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../../home/data/datasources/weather_remote_data_source.dart';
import '../../../home/data/models/weather_model.dart';
import '../../../home/data/repositories/weather_repository_impl.dart';
import '../../../home/domain/repositories/weather_repository.dart';
import 'package:marikina_flood_forecast/features/home/domain/entities/station_model.dart';
import 'package:marikina_flood_forecast/features/home/application/station_provider.dart';
import 'package:provider/provider.dart';
import '../widgets/data_item_widget.dart';
import '../widgets/station_search_delegate.dart';
import 'package:marikina_flood_forecast/features/profile/application/settings_view_model.dart';
import 'package:marikina_flood_forecast/core/conversions.dart';
import 'package:marikina_flood_forecast/features/dashboard/application/water_level_provider.dart';

class MainHomePage extends StatelessWidget {
  const MainHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      body: Stack(
        children: [
          Consumer3<StationProvider, SettingsViewModel, WaterLevelProvider>(
            builder: (context, stationProvider, settingsProvider, waterProvider, child) {
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Header(),
                    const SizedBox(height: 60),
                    _LocationHeader(provider: stationProvider),
                    const SizedBox(height: 16),
                    const _ImageCardListView(),
                    const SizedBox(height: 24),
                    const _SectionTitle(title: 'Data', subtitle: '(See Weather Updates)'),
                    const SizedBox(height: 16),
                    _DataSection(
                      stationProvider: stationProvider,
                      settingsProvider: settingsProvider,
                      waterProvider: waterProvider, 
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              );
            },
          ),
          const _SearchBar(),
        ],
      ),
    );
  }
}


//PRIVATE WIDGET CLASSES 

class _LocationHeader extends StatelessWidget {
  final StationProvider provider;
  const _LocationHeader({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: DropdownButtonFormField<Station>(
        value: provider.selectedStation,
        decoration: InputDecoration(
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 0, right: 8.0),
            child: Text(
              'Location:',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        style: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).textTheme.bodyLarge?.color,
        ),
        icon: Icon(Icons.arrow_drop_down, color: Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.6)),
        onChanged: (Station? newStation) {
          if (newStation != null) {
            provider.selectStation(newStation);
          }
        },
        items: provider.stations.map<DropdownMenuItem<Station>>((s) => DropdownMenuItem<Station>(value: s, child: Text(s.name))).toList(),
        menuMaxHeight: 250.0,
        alignment: Alignment.centerLeft,
      ),
    );
  }
}

class _DataSection extends StatelessWidget {
  final StationProvider stationProvider;
  final SettingsViewModel settingsProvider;
  final WaterLevelProvider waterProvider;
  const _DataSection({required this.stationProvider, required this.settingsProvider, required this.waterProvider});

  @override
  Widget build(BuildContext context) {
    if (stationProvider.isLoading || waterProvider.isLoading) {
      return const SizedBox(height: 110, child: Center(child: CircularProgressIndicator()));
    }
    if (stationProvider.errorMessage != null) {
      return SizedBox(height: 110, child: Center(child: Text(stationProvider.errorMessage!)));
    }
    if (stationProvider.weatherData != null) {
      return _DataIconListView(
        weather: stationProvider.weatherData!,
        settings: settingsProvider,
        waterLevel: waterProvider.points.isNotEmpty 
            ? waterProvider.points.last.level 
            : null,  // Get the latest water level
        waterError: waterProvider.error,
      );
    }
    return const SizedBox(height: 110, child: Center(child: Text('No weather data available.')));
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  const _SectionTitle({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(children: [
        Text(title, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
        if (subtitle != null) ...[
          const SizedBox(width: 8),
          Text(subtitle!, style: GoogleFonts.poppins(fontSize: 14, color: Colors.green, fontWeight: FontWeight.w500)),
        ]
      ]),
    );
  }
}

class _DataIconListView extends StatelessWidget {
  final CurrentWeather weather;
  final SettingsViewModel settings;
  final double? waterLevel; 
  final String? waterError;
  
  const _DataIconListView({
    required this.weather, 
    required this.settings, 
    this.waterLevel, 
    this.waterError,
  });

  @override
  Widget build(BuildContext context) {
    // Create a local variable to work around field promotion limitations
    final level = waterLevel;
    
    return SizedBox(
      height: 110,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16),
        children: [
          DataItem(
            icon: Icons.waves, 
            label: 'River Level', 
            value: level != null 
                ? '${level.toStringAsFixed(2)} m'  // Now using local variable
                : waterError != null 
                    ? 'Error' 
                    : 'Loading...',
            color: _getWaterLevelColor(level),
          ),
          DataItem(
            icon: Icons.thermostat,
            label: 'Temperature',
            value: UnitConverter.temperatureDisplay(weather.temperature, settings.temperatureUnit),
            color: Colors.orange,
          ),
          DataItem(
            icon: Icons.water_drop,
            label: 'Precipitation',
            value: UnitConverter.precipitationDisplay(weather.precipitation, settings.precipitationUnit),
            color: Colors.purple,
          ),
          DataItem(
            icon: Icons.opacity, 
            label: 'Humidity', 
            value: '${weather.humidity}%', 
            color: Colors.teal,
          ),
          DataItem(
            icon: Icons.air,
            label: 'Wind',
            value: UnitConverter.windSpeedDisplay(weather.windSpeed, settings.windSpeedUnit),
            color: Colors.lightBlue,
          ),
        ],
      ),
    );
  }

  // Helper method to determine color based on water level
  Color _getWaterLevelColor(double? level) {
    if (level == null) return Colors.blue;
    if (level < 12.0) return Colors.green;
    if (level < 15.0) return Colors.orange;
    if (level < 18.0) return Colors.red;
    return Colors.red[900]!;
  }
}


// 1. The Green Header
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: WaveClipper(),
      child: Container(
        height: 220,
        width: double.infinity,
        color: const Color(0xFF66BB6A),
        padding: const EdgeInsets.only(top: 40, left: 16, right: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Weather and Flood\nLevel Updates',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            // Placeholder for weather icon image
            const Icon(Icons.wb_cloudy, color: Colors.white, size: 60),
          ],
        ),
      ),
    );
  }
}

//  Clipper for the wave effect
class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 50);
    var firstControlPoint = Offset(size.width / 4, size.height);
    var firstEndPoint = Offset(size.width / 2.25, size.height - 30.0);
    path.quadraticBezierTo(firstControlPoint.dx, firstControlPoint.dy,
        firstEndPoint.dx, firstEndPoint.dy);

    var secondControlPoint =
        Offset(size.width - (size.width / 3.25), size.height - 65);
    var secondEndPoint = Offset(size.width, size.height - 40);
    path.quadraticBezierTo(secondControlPoint.dx, secondControlPoint.dy,
        secondEndPoint.dx, secondEndPoint.dy);

    path.lineTo(size.width, size.height - 40);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

//  Search Bar
class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 180,
      left: 16,
      right: 16,
      child: GestureDetector(
        onTap: () async {
          // Get the provider and the list of all stations BEFORE showing the search.
          final provider = context.read<StationProvider>();
          final allStations = provider.stations;

          //  opens the search page. It waits here until a result is selected.
          final Station? selectedStation = await showSearch<Station?>(
            context: context,
            delegate: StationSearchDelegate(allStations: allStations),
          );

          // After the user selects a station, the 'selectedStation' will have a value.
          if (selectedStation != null) {
            // Tell the provider to update the app with the newly selected station.
            provider.selectStation(selectedStation);
          }
        },
        // This container is styled to look exactly like a TextField.
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.search, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                'Search for a Location or River',
                style: TextStyle(color: Colors.grey[600], fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Horizontally scrolling image cards
class _ImageCardListView extends StatelessWidget {
  const _ImageCardListView();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 180,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16),
        children: const [
          _LocationImageCard(
            imagePath: 'assets/images/river_view1.png',
            title: 'River Level Insights',
            subtitle: '50 meters high',
          ),
          _LocationImageCard(
            imagePath: 'assets/images/river_view2.png',
            title: 'Windy River View',
            subtitle: '50 meters high',
          ),
        ],
      ),
    );
  }
}

class _LocationImageCard extends StatelessWidget {
  final String imagePath;
  final String title;
  final String subtitle;
  const _LocationImageCard({
    required this.imagePath,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              imagePath,
              height: 120,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(subtitle, style: const TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

