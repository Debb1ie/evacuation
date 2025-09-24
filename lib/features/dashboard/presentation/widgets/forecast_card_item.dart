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
        child: Row(
          children: [
            // Left side - Time and level info
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    forecast.timeLabel,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.white : Colors.black,
                    ),
                  ),
                  // Show model type if available
                  if (forecast.modelType != null) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E7D32).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: const Color(0xFF2E7D32).withOpacity(0.3),
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        forecast.modelDisplayName,
                        style: GoogleFonts.poppins(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF2E7D32),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'River Level: ${forecast.riverLevel} m',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: forecast.statusColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      forecast.waterStatus,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: forecast.statusColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Right side - Chart
            Expanded(
              flex: 1,
              child: Container(
                height: 80,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDarkMode ? Colors.grey[800] : Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: CustomPaint(
                  size: const Size(60, 30),
                  painter: WaterLevelBarChartPainter(
                    forecast: forecast,
                    isDarkMode: isDarkMode,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for water level bar chart visualization
class WaterLevelBarChartPainter extends CustomPainter {
  final RiverForecast forecast;
  final bool isDarkMode;

  WaterLevelBarChartPainter({required this.forecast, required this.isDarkMode});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // Get the number of bars to show based on time period
    final int barsToShow = _getBarsToShow();
    final double barWidth = size.width / (barsToShow * 2); // Space between bars
    final double maxBarHeight = size.height * 0.8;

    // Draw bars representing prediction periods
    for (int i = 0; i < barsToShow; i++) {
      final double x = i * (barWidth * 1.8) + barWidth * 0.2;

      // Calculate bar height based on position and current forecast level
      double barHeight;
      Color barColor;

      if (i == barsToShow - 1) {
        // Current/target prediction bar
        barHeight =
            maxBarHeight * (forecast.riverLevel / 20.0); // Normalize to 20m max
        barColor = forecast.statusColor;
      } else {
        // Historical/leading bars with slight variation
        final variation = (i % 2 == 0) ? 0.9 : 1.1;
        barHeight = (maxBarHeight * (forecast.riverLevel / 20.0)) * variation;
        barColor = forecast.statusColor.withOpacity(0.6);
      }

      paint.color = barColor;

      final rect = Rect.fromLTWH(
        x,
        size.height - barHeight,
        barWidth,
        barHeight,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        paint,
      );
    }

    // Draw trend line if more than one bar
    if (barsToShow > 1) {
      _drawTrendLine(canvas, size, barsToShow, maxBarHeight);
    }
  }

  int _getBarsToShow() {
    // Return number of bars based on prediction timeframe
    if (forecast.timeLabel.contains('1 Hour')) return 1;
    if (forecast.timeLabel.contains('3 Hour')) return 2;
    if (forecast.timeLabel.contains('6 Hour')) return 3;
    if (forecast.timeLabel.contains('12 Hour')) return 4;
    if (forecast.timeLabel.contains('24 Hour')) return 5;
    return 6; // 48 hours
  }

  void _drawTrendLine(
      Canvas canvas, Size size, int barsToShow, double maxBarHeight) {
    final paint = Paint()
      ..color = forecast.statusColor.withOpacity(0.8)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    final double barWidth = size.width / (barsToShow * 2);

    for (int i = 0; i < barsToShow; i++) {
      final double x = i * (barWidth * 1.8) + barWidth * 0.6;
      final variation = (i % 2 == 0) ? 0.9 : 1.1;
      final double y = size.height -
          (maxBarHeight * (forecast.riverLevel / 20.0)) * variation;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
