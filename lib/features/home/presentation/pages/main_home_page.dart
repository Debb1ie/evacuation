import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../home/data/models/weather_model.dart';
import 'package:marikina_flood_forecast/features/home/domain/entities/station_model.dart';
import 'package:marikina_flood_forecast/features/home/application/station_provider.dart';
import 'package:provider/provider.dart';
import '../widgets/data_item_widget.dart';
import 'package:marikina_flood_forecast/features/profile/application/settings_view_model.dart';
import 'package:marikina_flood_forecast/core/conversions.dart';
import 'package:marikina_flood_forecast/features/dashboard/application/water_level_provider.dart';

class MainHomePage extends StatelessWidget {
  const MainHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      body: Consumer3<StationProvider, SettingsViewModel, WaterLevelProvider>(
        builder: (context, stationProvider, settingsProvider, waterProvider, child) {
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
                const _SectionTitle(title: 'Current Conditions', subtitle: '(Live Data)'),
                const SizedBox(height: 12),
                _DataSection(
                  stationProvider: stationProvider,
                  settingsProvider: settingsProvider,
                  waterProvider: waterProvider, 
                ),
                const SizedBox(height: 20),
                
                // Prediction Graph Preview
                const _SectionTitle(title: 'Water Level Forecast', subtitle: '(Next 48 Hours)'),
                const SizedBox(height: 12),
                _PredictionGraphPreview(
                  stationProvider: stationProvider,
                  onViewDetails: () {}, // Placeholder for now
                ),
                const SizedBox(height: 24),
                
                // Main Feature Cards at bottom
                _MainFeaturesSection(),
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
            icon: Icons.thermostat_outlined,
            label: 'Temperature',
            value: UnitConverter.temperatureDisplay(weather.temperature, settings.temperatureUnit),
            color: Colors.orange,
          ),
          DataItem(
            icon: Icons.water_drop_outlined,
            label: 'Humidity',
            value: '${weather.humidity}%',
            color: Colors.teal,
          ),
          DataItem(
            icon: Icons.water_outlined,
            label: 'Dew Point',
            value: UnitConverter.temperatureDisplay(weather.dewPoint, settings.temperatureUnit),
            color: Colors.indigo,
          ),
          DataItem(
            icon: Icons.air,
            label: 'Wind',
            value: UnitConverter.windSpeedDisplay(weather.windSpeed, settings.windSpeedUnit),
            color: Colors.lightBlue,
          ),
          DataItem(
            icon: Icons.navigation_outlined,
            label: 'Wind Dir.',
            value: _getWindDirectionDisplay(weather.windDirection),
            color: Colors.blueGrey,
          ),
          DataItem(
            icon: Icons.air_sharp,
            label: 'Wind Gusts',
            value: UnitConverter.windSpeedDisplay(weather.windGusts, settings.windSpeedUnit),
            color: Colors.cyan,
          ),
          DataItem(
            icon: Icons.cloud_outlined,
            label: 'Cloud Cover',
            value: '${weather.cloudCover.round()}%',
            color: Colors.grey,
          ),
          DataItem(
            icon: Icons.umbrella_outlined,
            label: 'Precip.',
            value: UnitConverter.precipitationDisplay(weather.precipitation, settings.precipitationUnit),
            color: Colors.purple,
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
        'N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE',
        'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW'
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
              value: stationProvider.weatherData?.temperature.round().toString() ?? '--',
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
  const _MainFeaturesSection();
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
            description: 'Live water levels, weather conditions, and flood alerts',
            onTap: () {
              // Feature cards are informational for now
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
            description: 'AI-powered forecasts for water level trends and flood risk',
            onTap: () {
              // Feature cards are informational for now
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
              // Feature cards are informational for now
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

class _PredictionGraphPreview extends StatelessWidget {
  final StationProvider stationProvider;
  final VoidCallback? onViewDetails;
  
  const _PredictionGraphPreview({
    required this.stationProvider,
    this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Water Level Trend',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: onViewDetails,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View Details',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward,
                          size: 14,
                          color: Colors.green,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Simplified prediction chart
            Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: _buildSimplePredictionChart(context),
            ),
            const SizedBox(height: 12),
            // Time indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildTimeLabel('Now'),
                _buildTimeLabel('6h'),
                _buildTimeLabel('12h'),
                _buildTimeLabel('24h'),
                _buildTimeLabel('48h'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimplePredictionChart(BuildContext context) {
    // Sample data points using realistic Marikina water levels
    // In a real app, this would come from your prediction service
    final sampleData = [
      {'time': 0, 'level': 15.2},   // Current: Normal level
      {'time': 6, 'level': 15.8},   // 6h: Still normal
      {'time': 12, 'level': 16.5},  // 12h: Approaching alert
      {'time': 24, 'level': 17.2},  // 24h: Alarm level
      {'time': 48, 'level': 16.1},  // 48h: Decreasing back to normal
    ];

    return CustomPaint(
      painter: SimplePredictionChartPainter(
        dataPoints: sampleData,
        alertLevels: {
          'normal': 15.0,   // Normal baseline
          'advisory': 16.0, // Alert level
          'warning': 17.0,  // Alarm level
        },
      ),
      child: Container(),
    );
  }

  Widget _buildTimeLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.poppins(
        fontSize: 12,
        color: Colors.grey[600],
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class SimplePredictionChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> dataPoints;
  final Map<String, double> alertLevels;

  SimplePredictionChartPainter({
    required this.dataPoints,
    required this.alertLevels,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final alertPaint = Paint()
      ..color = Colors.orange.withOpacity(0.3)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    // Draw alert level line (updated for realistic water levels)
    final alertY = size.height - ((alertLevels['advisory']! - 14) / 6) * size.height;
    canvas.drawLine(
      Offset(0, alertY),
      Offset(size.width, alertY),
      alertPaint,
    );

    if (dataPoints.length < 2) return;

    // Create path for the water level trend
    final path = Path();
    bool firstPoint = true;

    for (int i = 0; i < dataPoints.length; i++) {
      final point = dataPoints[i];
      final x = (i / (dataPoints.length - 1)) * size.width;
      final y = size.height - ((point['level'] - 14) / 6) * size.height;

      if (firstPoint) {
        path.moveTo(x, y);
        firstPoint = false;
      } else {
        path.lineTo(x, y);
      }

      // Draw data points
      final pointPaint = Paint()
        ..color = _getColorForLevel(point['level'])
        ..style = PaintingStyle.fill;
      
      canvas.drawCircle(Offset(x, y), 4, pointPaint);
    }

    canvas.drawPath(path, paint);
  }

  Color _getColorForLevel(double level) {
    if (level < alertLevels['normal']!) return Colors.green;
    if (level < alertLevels['advisory']!) return Colors.orange;
    if (level < alertLevels['warning']!) return Colors.red;
    return Colors.red[900]!;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}