import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../home/data/models/weather_model.dart';
import 'package:marikina_flood_forecast/features/home/domain/entities/station_model.dart'
    as StationModel;
import 'package:marikina_flood_forecast/features/home/application/station_provider.dart';
import 'package:provider/provider.dart';
import '../widgets/data_item_widget.dart';
import 'package:marikina_flood_forecast/features/profile/application/settings_view_model.dart';
import 'package:marikina_flood_forecast/core/conversions.dart';
import 'package:marikina_flood_forecast/features/dashboard/application/water_level_provider.dart';
import 'package:marikina_flood_forecast/features/dashboard/application/river_prediction_provider.dart';
import 'package:marikina_flood_forecast/services/river_prediction_api_client.dart'
    show StationPrediction;
import 'package:marikina_flood_forecast/services/river_prediction_api_client.dart';

class MainHomePage extends StatelessWidget {
  final VoidCallback? onDashboardTap;
  final VoidCallback? onEvacuationTap;
  final VoidCallback? onForecastTap;

  const MainHomePage({
    super.key,
    this.onDashboardTap,
    this.onEvacuationTap,
    this.onForecastTap,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Consumer4<StationProvider, SettingsViewModel, WaterLevelProvider,
          RiverPredictionProvider>(
        builder: (context, stationProvider, settingsProvider, waterProvider,
            riverProvider, child) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Header(),
                const SizedBox(height: 12),
                _LocationHeader(provider: stationProvider),
                const SizedBox(height: 16),

                // Quick Status Cards
                _QuickStatusSection(
                  stationProvider: stationProvider,
                  settingsProvider: settingsProvider,
                  waterProvider: waterProvider,
                ),
                const SizedBox(height: 20),

                // Current Conditions
                const _SectionTitle(
                    title: 'Current Conditions', subtitle: '(Live Data)'),
                const SizedBox(height: 12),
                _DataSection(
                  stationProvider: stationProvider,
                  settingsProvider: settingsProvider,
                  waterProvider: waterProvider,
                ),
                const SizedBox(height: 20),

                // Water Level Forecast
                const _SectionTitle(
                    title: 'Water Level Forecast', subtitle: '(Next 48 Hours)'),
                const SizedBox(height: 12),
                _WaterLevelForecastChart(
                  stationProvider: stationProvider,
                  waterProvider: waterProvider,
                  riverProvider: riverProvider,
                ),
                const SizedBox(height: 24),

                // Main Feature Cards at bottom
                _MainFeaturesSection(
                  onDashboardTap: onDashboardTap,
                  onEvacuationTap: onEvacuationTap,
                  onForecastTap: onForecastTap,
                ),
                const SizedBox(height: 100),
              ],
            ),
          );
        },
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Monitoring Station',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
          const SizedBox(height: 12),
          // Dropdown Station Selection
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<StationModel.Station>(
                value: provider.selectedStation,
                isExpanded: true,
                icon: const Icon(Icons.arrow_drop_down),
                onChanged: (StationModel.Station? newStation) {
                  if (newStation != null) {
                    provider.selectStation(newStation);
                  }
                },
                items: provider.stations
                    .map<DropdownMenuItem<StationModel.Station>>(
                        (StationModel.Station station) {
                  return DropdownMenuItem<StationModel.Station>(
                    value: station,
                    child: Text(
                      station.name,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DataSection extends StatelessWidget {
  final StationProvider stationProvider;
  final SettingsViewModel settingsProvider;
  final WaterLevelProvider waterProvider;
  const _DataSection(
      {required this.stationProvider,
      required this.settingsProvider,
      required this.waterProvider});

  @override
  Widget build(BuildContext context) {
    if (stationProvider.isLoading || waterProvider.isLoading) {
      return const SizedBox(
          height: 110, child: Center(child: CircularProgressIndicator()));
    }
    if (stationProvider.errorMessage != null) {
      return SizedBox(
          height: 110,
          child: Center(child: Text(stationProvider.errorMessage!)));
    }
    if (stationProvider.weatherData != null) {
      return _DataIconListView(
        weather: stationProvider.weatherData!,
        settings: settingsProvider,
        waterLevel: waterProvider.points.isNotEmpty
            ? waterProvider.points.last.level
            : null, // Get the latest water level
        waterError: waterProvider.error,
      );
    }
    return const SizedBox(
        height: 110, child: Center(child: Text('No weather data available.')));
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
        Text(title,
            style:
                GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
        if (subtitle != null) ...[
          const SizedBox(width: 8),
          Text(subtitle!,
              style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.green,
                  fontWeight: FontWeight.w500)),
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

    // Define consistent theme color for all data items
    const primaryDataColor = Color(0xFF2196F3); // Consistent blue theme

    return Container(
      height: 110,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(
            left: 16, right: 16), // Added right padding for better scrolling
        physics: const BouncingScrollPhysics(), // Better scroll physics
        children: [
          DataItem(
            icon: Icons.waves,
            label: 'River Level',
            value: level != null
                ? '${level.toStringAsFixed(2)} m' // Now using local variable
                : waterError != null
                    ? 'Error'
                    : 'Loading...',
            color: _getWaterLevelColor(
                level), // Keep dynamic color for water level status
          ),
          DataItem(
            icon: Icons.thermostat_outlined,
            label: 'Temperature',
            value: UnitConverter.temperatureDisplay(
                weather.temperature, settings.temperatureUnit),
            color: primaryDataColor,
          ),
          DataItem(
            icon: Icons.water_drop_outlined,
            label: 'Humidity',
            value: '${weather.humidity}%',
            color: primaryDataColor,
          ),
          DataItem(
            icon: Icons.water_outlined,
            label: 'Dew Point',
            value: UnitConverter.temperatureDisplay(
                weather.dewPoint, settings.temperatureUnit),
            color: primaryDataColor,
          ),
          DataItem(
            icon: Icons.air,
            label: 'Wind Speed',
            value: UnitConverter.windSpeedDisplay(
                weather.windSpeed, settings.windSpeedUnit),
            color: primaryDataColor,
          ),
          DataItem(
            icon: Icons.navigation_outlined,
            label: 'Wind Dir.',
            value: _getWindDirectionDisplay(weather.windDirection),
            color: primaryDataColor,
          ),
          DataItem(
            icon: Icons.air_sharp,
            label: 'Wind Gusts',
            value: UnitConverter.windSpeedDisplay(
                weather.windGusts, settings.windSpeedUnit),
            color: primaryDataColor,
          ),
          DataItem(
            icon: Icons.cloud_outlined,
            label: 'Cloud Cover',
            value: '${weather.cloudCover.round()}%',
            color: primaryDataColor,
          ),
          DataItem(
            icon: Icons.umbrella_outlined,
            label: 'Precipitation',
            value: UnitConverter.precipitationDisplay(
                weather.precipitation, settings.precipitationUnit),
            color: primaryDataColor,
          ),
          DataItem(
            icon: Icons.compress,
            label: 'Pressure',
            value: '${weather.pressure.round()} hPa',
            color: Colors.green,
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

  // Helper method to convert wind direction degrees to compass direction
  String _getWindDirectionDisplay(double degrees) {
    const directions = [
      'N',
      'NNE',
      'NE',
      'ENE',
      'E',
      'ESE',
      'SE',
      'SSE',
      'S',
      'SSW',
      'SW',
      'WSW',
      'W',
      'WNW',
      'NW',
      'NNW'
    ];
    final index = ((degrees + 11.25) / 22.5).floor() % 16;
    return '${directions[index]} (${degrees.round()}°)';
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
        height: 160,
        width: double.infinity,
        color: const Color(0xFF66BB6A),
        padding: const EdgeInsets.only(top: 30, left: 16, right: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'HydroCast',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 36,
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

// New sections for enhanced home page

class _QuickStatusSection extends StatelessWidget {
  final StationProvider stationProvider;
  final SettingsViewModel settingsProvider;
  final WaterLevelProvider waterProvider;

  const _QuickStatusSection({
    required this.stationProvider,
    required this.settingsProvider,
    required this.waterProvider,
  });

  @override
  Widget build(BuildContext context) {
    final waterLevel = waterProvider.points.isNotEmpty
        ? waterProvider.points.last.level
        : null;

    final alertStatus = _getAlertStatus(waterLevel);
    final weatherIcon = _getWeatherIcon(stationProvider.weatherData);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        children: [
          // Water Level Status Card
          Expanded(
            child: _StatusCard(
              icon: Icons.waves,
              title: 'Water Level',
              value: waterLevel?.toStringAsFixed(1) ?? '--',
              unit: 'm',
              status: alertStatus['text']!,
              color: alertStatus['color']! as Color,
            ),
          ),
          const SizedBox(width: 12),
          // Weather Status Card
          Expanded(
            child: _StatusCard(
              icon: weatherIcon,
              title: 'Weather',
              value:
                  stationProvider.weatherData?.temperature.round().toString() ??
                      '--',
              unit: '°C',
              status: _getWeatherStatus(stationProvider.weatherData),
              color: Colors.blue,
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _getAlertStatus(double? level) {
    if (level == null) return {'text': 'No Data', 'color': Colors.grey};

    // Use actual station data for accurate thresholds
    final station = stationProvider.selectedStation;

    if (level < station.alertLevel) {
      return {'text': 'Normal', 'color': Colors.green};
    } else if (level < station.alarmLevel) {
      return {'text': 'Alert', 'color': Colors.orange};
    } else if (level < station.criticalLevel) {
      return {'text': 'Alarm', 'color': Colors.red};
    } else {
      return {'text': 'Critical', 'color': Colors.red[900]!};
    }
  }

  IconData _getWeatherIcon(CurrentWeather? weather) {
    if (weather == null) return Icons.help_outline;
    if (weather.precipitation > 5.0) return Icons.thunderstorm;
    if (weather.cloudCover > 70) return Icons.cloud;
    if (weather.cloudCover > 30) return Icons.wb_cloudy;
    return Icons.wb_sunny;
  }

  String _getWeatherStatus(CurrentWeather? weather) {
    if (weather == null) return 'No Data';
    if (weather.precipitation > 5.0) return 'Rainy';
    if (weather.cloudCover > 70) return 'Cloudy';
    if (weather.cloudCover > 30) return 'Partly Cloudy';
    return 'Clear';
  }
}

class _StatusCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String unit;
  final String status;
  final Color color;

  const _StatusCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.unit,
    required this.status,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MainFeaturesSection extends StatelessWidget {
  final VoidCallback? onDashboardTap;
  final VoidCallback? onEvacuationTap;
  final VoidCallback? onForecastTap;

  const _MainFeaturesSection({
    this.onDashboardTap,
    this.onEvacuationTap,
    this.onForecastTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Features',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _FeatureCard(
            icon: Icons.monitor,
            title: 'Real-time Monitoring',
            description:
                'Live water levels, weather conditions, and flood alerts',
            onTap: () {
              // Navigate to monitoring dashboard tab
              if (onDashboardTap != null) {
                onDashboardTap!();
              }
            },
            gradient: const LinearGradient(
              colors: [Color(0xFF4FC3F7), Color(0xFF29B6F6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          const SizedBox(height: 12),
          _FeatureCard(
            icon: Icons.trending_up,
            title: 'Flood Prediction',
            description:
                'AI-powered forecasts for water level trends and flood risk',
            onTap: () {
              // Navigate to flood forecast tab
              if (onForecastTap != null) {
                onForecastTap!();
              }
            },
            gradient: const LinearGradient(
              colors: [Color(0xFF66BB6A), Color(0xFF4CAF50)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          const SizedBox(height: 12),
          _FeatureCard(
            icon: Icons.emergency,
            title: 'Evacuation Centers',
            description: 'Find nearby safe zones and emergency facilities',
            onTap: () {
              // Navigate to evacuation tab
              if (onEvacuationTap != null) {
                onEvacuationTap!();
              }
            },
            gradient: const LinearGradient(
              colors: [Color(0xFFFF7043), Color(0xFFFF5722)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;
  final Gradient gradient;

  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: gradient.colors.first.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.white.withOpacity(0.8),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}

class _WaterLevelForecastChart extends StatelessWidget {
  final StationProvider stationProvider;
  final WaterLevelProvider waterProvider;
  final RiverPredictionProvider riverProvider;

  const _WaterLevelForecastChart({
    required this.stationProvider,
    required this.waterProvider,
    required this.riverProvider,
  });

  @override
  Widget build(BuildContext context) {
    final station = stationProvider.selectedStation;
    final currentLevel = waterProvider.points.isNotEmpty
        ? waterProvider.points.last.level
        : station.baselineWaterLevel;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Water Level Forecast',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      station.name,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Current: ${currentLevel.toStringAsFixed(2)} m',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: _getWaterLevelColor(currentLevel, station),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Loading or Chart Display
            if (riverProvider.isLoading || riverProvider.isInitializing)
              Container(
                height: 200,
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 8),
                      Text('Loading river forecast data...'),
                    ],
                  ),
                ),
              )
            else if (riverProvider.error != null)
              Container(
                height: 200,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text(
                        'Unable to load forecast data',
                        style: GoogleFonts.poppins(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              )
            else
              // Water Level Chart with all time steps on X-axis
              Container(
                height: 240,
                child: CustomPaint(
                  painter: WaterLevelForecastPainter(
                    station: station,
                    currentLevel: currentLevel,
                    forecastData: _getRiverForecastData(station),
                  ),
                  child: Container(),
                ),
              ),

            // Legend
            const SizedBox(height: 12),
            _buildLegend(station),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend(StationModel.Station station) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _LegendItem('Normal', Colors.green,
            '< ${station.alertLevel.toStringAsFixed(1)}m'),
        _LegendItem('Alert', Colors.orange,
            '${station.alertLevel.toStringAsFixed(1)}m'),
        _LegendItem(
            'Alarm', Colors.red, '${station.alarmLevel.toStringAsFixed(1)}m'),
        _LegendItem('Critical', Colors.red.shade700,
            '${station.criticalLevel.toStringAsFixed(1)}m'),
      ],
    );
  }

  Map<String, double> _getRiverForecastData(StationModel.Station station) {
    // Get forecast data from river prediction provider - specifically use ablated model
    final predictions = riverProvider.getPredictions('ablated');
    if (predictions == null) {
      // Return dummy data if no predictions available
      final currentLevel = waterProvider.points.isNotEmpty
          ? waterProvider.points.last.level
          : station.baselineWaterLevel;

      return {
        '1h': currentLevel + 0.1,
        '3h': currentLevel + 0.3,
        '6h': currentLevel + 0.6,
        '12h': currentLevel + 1.1,
        '24h': currentLevel + 1.8,
        '48h': currentLevel + 0.9,
      };
    }

    // Find station predictions for the selected station
    final stationPrediction = predictions.predictions
        .where((StationPrediction prediction) =>
            prediction.station.toLowerCase() == station.name.toLowerCase())
        .firstOrNull;

    if (stationPrediction == null) {
      // Return dummy data if station not found
      final currentLevel = waterProvider.points.isNotEmpty
          ? waterProvider.points.last.level
          : station.baselineWaterLevel;

      return {
        '1h': currentLevel + 0.1,
        '3h': currentLevel + 0.3,
        '6h': currentLevel + 0.6,
        '12h': currentLevel + 1.1,
        '24h': currentLevel + 1.8,
        '48h': currentLevel + 0.9,
      };
    }

    // Extract actual prediction data
    final forecastData = <String, double>{};
    final timeHorizons = ['1h', '3h', '6h', '12h', '24h', '48h'];

    for (final horizon in timeHorizons) {
      final prediction = stationPrediction.predictions[horizon];
      if (prediction != null) {
        forecastData[horizon] = prediction;
      }
    }

    return forecastData;
  }

  Color _getWaterLevelColor(double level, StationModel.Station station) {
    if (level >= station.criticalLevel) return Colors.red.shade700;
    if (level >= station.alarmLevel) return Colors.red;
    if (level >= station.alertLevel) return Colors.orange;
    return Colors.green;
  }
}

class _LegendItem extends StatelessWidget {
  final String label;
  final Color color;
  final String value;

  const _LegendItem(this.label, this.color, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 12,
          height: 3,
          color: color,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 8,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
}

class WaterLevelForecastPainter extends CustomPainter {
  final StationModel.Station station;
  final double currentLevel;
  final Map<String, double> forecastData;

  WaterLevelForecastPainter({
    required this.station,
    required this.currentLevel,
    required this.forecastData,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Define chart area with more space for Y-axis labels and bottom padding
    final chartRect = Rect.fromLTRB(50, 20, size.width - 20, size.height - 60);

    // Calculate Y-axis range with better bounds to prevent overlap
    final validForecastValues = forecastData.values
        .where((value) => value > 0 && value.isFinite)
        .toList();
    final allValues = [
      currentLevel,
      ...validForecastValues,
      station.alertLevel,
      station.alarmLevel,
      station.criticalLevel,
    ].where((value) => value.isFinite).toList();

    // Ensure we have at least some values to work with
    if (allValues.isEmpty) {
      allValues.addAll([
        currentLevel,
        station.alertLevel,
        station.alarmLevel,
        station.criticalLevel
      ]);
    }

    final minDataValue = allValues.reduce((a, b) => a < b ? a : b);
    final maxDataValue = allValues.reduce((a, b) => a > b ? a : b);

    // Add padding to Y-axis range (10% padding on each end)
    final dataRange = maxDataValue - minDataValue;
    final padding = dataRange * 0.1;

    final minY =
        (minDataValue - padding).clamp(0.0, double.infinity).toDouble();
    final maxY = (maxDataValue + padding).toDouble();
    final range = (maxY - minY).toDouble();

    // Draw Y-axis threshold lines
    _drawThresholdLines(canvas, chartRect, minY, range);

    // Draw Y-axis labels
    _drawYAxisLabels(canvas, chartRect, minY, maxY);

    // Draw X-axis labels for all time steps
    _drawXAxisLabels(canvas, chartRect);

    // Draw forecast line connecting all time steps
    _drawForecastLine(canvas, chartRect, minY, range);

    // Draw current level indicator
    _drawCurrentLevelIndicator(canvas, chartRect, minY, range);
  }

  void _drawThresholdLines(
      Canvas canvas, Rect rect, double minY, double range) {
    final alertY =
        rect.bottom - ((station.alertLevel - minY) / range) * rect.height;
    final alarmY =
        rect.bottom - ((station.alarmLevel - minY) / range) * rect.height;
    final criticalY =
        rect.bottom - ((station.criticalLevel - minY) / range) * rect.height;

    // Alert level line
    canvas.drawLine(
      Offset(rect.left, alertY),
      Offset(rect.right, alertY),
      Paint()
        ..color = Colors.orange.withOpacity(0.3)
        ..strokeWidth = 1,
    );

    // Alarm level line
    canvas.drawLine(
      Offset(rect.left, alarmY),
      Offset(rect.right, alarmY),
      Paint()
        ..color = Colors.red.withOpacity(0.3)
        ..strokeWidth = 1,
    );

    // Critical level line
    canvas.drawLine(
      Offset(rect.left, criticalY),
      Offset(rect.right, criticalY),
      Paint()
        ..color = Colors.red.shade700.withOpacity(0.3)
        ..strokeWidth = 1,
    );
  }

  void _drawYAxisLabels(Canvas canvas, Rect rect, double minY, double maxY) {
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    // Draw Y-axis threshold labels with better positioning
    final levels = [
      station.alertLevel,
      station.alarmLevel,
      station.criticalLevel
    ];
    final range = maxY - minY;

    for (int i = 0; i < levels.length; i++) {
      final levelY = rect.bottom - ((levels[i] - minY) / range) * rect.height;

      // Only draw label if it's within the visible chart area with some margin
      if (levelY >= rect.top + 15 && levelY <= rect.bottom - 15) {
        textPainter.text = TextSpan(
          text: '${levels[i].toStringAsFixed(1)}m',
          style: GoogleFonts.poppins(
            fontSize: 9,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        );
        textPainter.layout();
        textPainter.paint(canvas, Offset(5, levelY - textPainter.height / 2));
      }
    }

    // Also draw min and max labels for reference
    textPainter.text = TextSpan(
      text: '${maxY.toStringAsFixed(1)}m',
      style: GoogleFonts.poppins(
        fontSize: 8,
        color: Colors.grey.shade500,
      ),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(5, rect.top - 2));

    textPainter.text = TextSpan(
      text: '${minY.toStringAsFixed(1)}m',
      style: GoogleFonts.poppins(
        fontSize: 8,
        color: Colors.grey.shade500,
      ),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(5, rect.bottom - textPainter.height + 2));
  }

  void _drawXAxisLabels(Canvas canvas, Rect rect) {
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    final timeSteps = ['1H', '3H', '6H', '12H', '24H', '48H'];

    for (int i = 0; i < timeSteps.length; i++) {
      final x = rect.left + (i / (timeSteps.length - 1)) * rect.width;

      textPainter.text = TextSpan(
        text: timeSteps[i],
        style: GoogleFonts.poppins(
          fontSize: 10,
          color: Colors.grey.shade600,
        ),
      );
      textPainter.layout();
      textPainter.paint(
          canvas, Offset(x - textPainter.width / 2, rect.bottom + 10));
    }
  }

  void _drawForecastLine(Canvas canvas, Rect rect, double minY, double range) {
    final timeSteps = ['1h', '3h', '6h', '12h', '24h', '48h'];
    final path = Path();
    final paint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    bool pathStarted = false;

    for (int i = 0; i < timeSteps.length; i++) {
      final prediction = forecastData[timeSteps[i]];
      if (prediction == null) continue;

      final x = rect.left + (i / (timeSteps.length - 1)) * rect.width;
      final y = rect.bottom - ((prediction - minY) / range) * rect.height;

      if (!pathStarted) {
        path.moveTo(x, y);
        pathStarted = true;
      } else {
        path.lineTo(x, y);
      }

      // Draw data points with color based on level
      canvas.drawCircle(
        Offset(x, y),
        4,
        Paint()
          ..color = _getColorForLevel(prediction)
          ..style = PaintingStyle.fill,
      );

      // Draw white border around points for better visibility
      canvas.drawCircle(
        Offset(x, y),
        4,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke,
      );
    }

    if (pathStarted) {
      canvas.drawPath(path, paint);
    }
  }

  void _drawCurrentLevelIndicator(
      Canvas canvas, Rect rect, double minY, double range) {
    final y = rect.bottom - ((currentLevel - minY) / range) * rect.height;

    // Draw current level line (dashed)
    final dashPaint = Paint()
      ..color = _getColorForLevel(currentLevel).withOpacity(0.7)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    _drawDashedLine(
        canvas, Offset(rect.left, y), Offset(rect.right, y), dashPaint);

    // Draw current level indicator at the start
    canvas.drawCircle(
      Offset(rect.left, y),
      6,
      Paint()
        ..color = _getColorForLevel(currentLevel)
        ..style = PaintingStyle.fill,
    );

    // Add white border
    canvas.drawCircle(
      Offset(rect.left, y),
      6,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dashWidth = 5;
    const dashSpace = 3;
    double distance = (end - start).distance;
    double currentDistance = 0;

    while (currentDistance < distance) {
      final dashEnd = currentDistance + dashWidth;
      if (dashEnd > distance) {
        canvas.drawLine(
          start + (end - start) * (currentDistance / distance),
          end,
          paint,
        );
        break;
      }

      canvas.drawLine(
        start + (end - start) * (currentDistance / distance),
        start + (end - start) * (dashEnd / distance),
        paint,
      );

      currentDistance = dashEnd + dashSpace;
    }
  }

  Color _getColorForLevel(double level) {
    if (level >= station.criticalLevel) return Colors.red.shade700;
    if (level >= station.alarmLevel) return Colors.red;
    if (level >= station.alertLevel) return Colors.orange;
    return Colors.green;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
