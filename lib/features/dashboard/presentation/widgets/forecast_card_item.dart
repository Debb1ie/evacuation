import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/flood_forecast_data.dart';
import '../pages/prediction_details_page.dart';

/// Individual forecast card widget for displaying time-based river predictions
class ForecastCardItem extends StatelessWidget {
  final RiverForecast forecast;

  const ForecastCardItem({
    super.key,
    required this.forecast,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PredictionDetailsPage(forecast: forecast),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF2A2A2A) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Time label and model badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  forecast.timeLabel,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                if (forecast.modelType != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E7D32).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFF2E7D32).withOpacity(0.3),
                        width: 0.5,
                      ),
                    ),
                    child: Text(
                      forecast.modelDisplayName,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF2E7D32),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 16),

            // Main status indicator section
            _buildStatusIndicator(isDarkMode),

            const SizedBox(height: 16),

            // Mini timeline
            _buildMiniTimeline(isDarkMode),
          ],
        ),
      ),
    );
  }

  /// Build the main status indicator with large water level display
  Widget _buildStatusIndicator(bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: forecast.statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: forecast.statusColor.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          // Left side: Icon and level
          Expanded(
            child: Row(
              children: [
                // Water droplet icon
                Icon(
                  Icons.water_drop,
                  size: 32,
                  color: forecast.statusColor,
                ),
                const SizedBox(width: 12),
                
                // Water level
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${forecast.riverLevel.toStringAsFixed(2)} m',
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: forecast.statusColor,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Water Level',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Right side: Status badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: forecast.statusColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              forecast.waterStatus.toUpperCase(),
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build mini timeline showing progression
  Widget _buildMiniTimeline(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Timeline label
        Text(
          'Progression',
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 12),
        
        // Timeline points
        SizedBox(
          height: 60,
          child: CustomPaint(
            painter: MiniTimelinePainter(
              forecast: forecast,
              isDarkMode: isDarkMode,
            ),
            child: Container(),
          ),
        ),
        
        // Time labels positioned to match points
        const SizedBox(height: 8),
        _buildTimeLabels(isDarkMode),
      ],
    );
  }

  /// Build time labels positioned to match their points on the timeline
  Widget _buildTimeLabels(bool isDarkMode) {
    final allPredictions = forecast.allPredictions;
    if (allPredictions == null || allPredictions.isEmpty) {
      return const SizedBox.shrink();
    }

    // Define the time horizons in hours for positioning
    const timeHorizons = {
      '1h': 1.0,
      '3h': 3.0,
      '6h': 6.0,
      '12h': 12.0,
      '24h': 24.0,
      '48h': 48.0,
    };

    // Create list of time labels with their positions
    final labels = <MapEntry<double, String>>[
      const MapEntry(0.0, 'Now'), // Current reading at position 0
    ];
    
    for (final entry in allPredictions.entries) {
      final timeInHours = timeHorizons[entry.key] ?? 0.0;
      labels.add(MapEntry(timeInHours, entry.key));
    }

    // Sort by time
    labels.sort((a, b) => a.key.compareTo(b.key));

    const maxTimeHours = 48.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          height: 20,
          child: Stack(
            children: labels.map((label) {
              final position = (label.key / maxTimeHours) * constraints.maxWidth;
              final isLast = label.key == labels.last.key;
              
              return Positioned(
                left: position,
                child: Transform.translate(
                  offset: const Offset(-10, 0), // Center the text
                  child: SizedBox(
                    width: 20,
                    child: Text(
                      label.value,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: isLast ? FontWeight.w600 : FontWeight.normal,
                        color: isLast 
                            ? forecast.statusColor 
                            : (isDarkMode ? Colors.grey[500] : Colors.grey[600]),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}

/// Simple mini timeline painter showing water level progression
class MiniTimelinePainter extends CustomPainter {
  final RiverForecast forecast;
  final bool isDarkMode;

  MiniTimelinePainter({required this.forecast, required this.isDarkMode});

  @override
  void paint(Canvas canvas, Size size) {
    // Get real predictions from API
    final allPredictions = forecast.allPredictions;
    if (allPredictions == null || allPredictions.isEmpty) return;

    // Define the time horizons in hours for positioning
    const timeHorizons = {
      '1h': 1.0,
      '3h': 3.0,
      '6h': 6.0,
      '12h': 12.0,
      '24h': 24.0,
      '48h': 48.0,
    };

    // Create points with their actual time positions
    // Start with "now" point (current reading at time 0)
    final points = <MapEntry<double, double>>[
      MapEntry(0.0, forecast.riverLevel), // Current reading at position 0
    ];
    
    for (final entry in allPredictions.entries) {
      final timeInHours = timeHorizons[entry.key] ?? 0.0;
      points.add(MapEntry(timeInHours, entry.value));
    }

    if (points.isEmpty) return;

    // Sort by time
    points.sort((a, b) => a.key.compareTo(b.key));

    // Calculate bounds for water level (Y-axis)
    final waterLevels = points.map((p) => p.value).toList();
    final minValue = waterLevels.reduce((a, b) => a < b ? a : b);
    final maxValue = waterLevels.reduce((a, b) => a > b ? a : b);
    final range = maxValue - minValue;
    final displayMin = range > 0 ? minValue - range * 0.1 : minValue - 0.5;
    final displayMax = range > 0 ? maxValue + range * 0.1 : maxValue + 0.5;

    // Max time is 48 hours for positioning
    const maxTimeHours = 48.0;

    // Draw connecting line
    _drawConnectingLine(canvas, size, points, displayMin, displayMax, maxTimeHours);
    
    // Draw points
    _drawPoints(canvas, size, points, displayMin, displayMax, maxTimeHours);
  }

  void _drawConnectingLine(
    Canvas canvas,
    Size size,
    List<MapEntry<double, double>> points,
    double minValue,
    double maxValue,
    double maxTimeHours,
  ) {
    if (points.length < 2) return;
    
    final paint = Paint()
      ..color = (isDarkMode ? Colors.grey[700] : Colors.grey[300])!
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();

    for (int i = 0; i < points.length; i++) {
      final timeInHours = points[i].key;
      final waterLevel = points[i].value;
      
      // X position based on time (0 to 48 hours)
      final x = (timeInHours / maxTimeHours) * size.width;
      
      // Y position based on water level
      final normalizedValue = (waterLevel - minValue) / (maxValue - minValue);
      final y = size.height - (normalizedValue * size.height * 0.7) - size.height * 0.15;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);
  }

  void _drawPoints(
    Canvas canvas,
    Size size,
    List<MapEntry<double, double>> points,
    double minValue,
    double maxValue,
    double maxTimeHours,
  ) {
    for (int i = 0; i < points.length; i++) {
      final timeInHours = points[i].key;
      final waterLevel = points[i].value;
      
      // X position based on time (0 to 48 hours)
      final x = (timeInHours / maxTimeHours) * size.width;
      
      // Y position based on water level
      final normalizedValue = (waterLevel - minValue) / (maxValue - minValue);
      final y = size.height - (normalizedValue * size.height * 0.7) - size.height * 0.15;

      final isLast = i == points.length - 1;
      final pointColor = isLast ? forecast.statusColor : (isDarkMode ? Colors.grey[600] : Colors.grey[400])!;
      final pointSize = isLast ? 7.0 : 5.0;

      // Draw point background (white/dark circle)
      final bgPaint = Paint()
        ..color = isDarkMode ? const Color(0xFF2A2A2A) : Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x, y), pointSize + 2, bgPaint);

      // Draw point
      final paint = Paint()
        ..color = pointColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x, y), pointSize, paint);

      // Draw value label above point
      final textPainter = TextPainter(
        text: TextSpan(
          text: waterLevel.toStringAsFixed(1),
          style: TextStyle(
            color: pointColor,
            fontSize: 9,
            fontWeight: isLast ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, y - pointSize - textPainter.height - 4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
