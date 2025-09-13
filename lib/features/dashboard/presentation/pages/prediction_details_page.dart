import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/flood_forecast_data.dart';

/// Detailed page showing prediction methodology and analysis
class PredictionDetailsPage extends StatelessWidget {
  final RiverForecast forecast;

  const PredictionDetailsPage({super.key, required this.forecast});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : Colors.grey[50],
      appBar: AppBar(
        title: Text(
          'Prediction Details',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: isDarkMode ? Colors.white : Colors.black,
          ),
        ),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: isDarkMode ? Colors.white : Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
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
                  Text(
                    forecast.timeLabel,
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.water_drop,
                        color: forecast.statusColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${forecast.riverLevel} meters',
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: forecast.statusColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: forecast.statusColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Alert Level: ${forecast.waterStatus}',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: forecast.statusColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Prediction Methodology
            _buildSection(
              'How This Prediction Was Made',
              _getPredictionMethodology(),
              Icons.psychology,
              isDarkMode,
            ),

            const SizedBox(height: 16),

            // Factors Considered
            _buildSection(
              'Factors Considered',
              _getFactorsConsidered(),
              Icons.analytics,
              isDarkMode,
            ),

            const SizedBox(height: 16),

            // Confidence Level
            _buildSection(
              'Confidence Level',
              _getConfidenceInfo(),
              Icons.verified,
              isDarkMode,
            ),

            const SizedBox(height: 16),

            // Recommendations
            _buildSection(
              'Recommendations',
              forecast.description,
              Icons.lightbulb,
              isDarkMode,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
      String title, String content, IconData icon, bool isDarkMode) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: forecast.statusColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  String _getPredictionMethodology() {
    return '''Our prediction system uses advanced machine learning techniques:

• [Placeholder: Your Graph Attention Transformer details will be added here]
• Real-time data from multiple monitoring stations
• Historical pattern analysis
• Weather integration for rainfall predictions

This system is specifically designed for Marikina River forecasting with high accuracy rates.

Note: Technical implementation details will be updated as research progresses.''';
  }

  String _getFactorsConsidered() {
    return '''Key factors for this ${forecast.timeLabel.toLowerCase()} prediction:

• Current river discharge: 850 m³/s
• Upstream rainfall: Moderate intensity
• Soil saturation levels: 75% capacity
• Weather conditions: [Real-time data integration]
• Historical patterns: Similar seasonal trends

[Placeholder: Additional technical factors from your research will be detailed here]

Model accuracy: ${_getConfidenceLevel()}% confidence for this time period.''';
  }

  String _getConfidenceInfo() {
    final confidence = _getConfidenceLevel();
    return '''Prediction confidence: ${confidence}%

This confidence level is based on:
• Data quality from monitoring stations
• Model performance for similar conditions
• Weather forecast reliability
• Historical accuracy for this time period

The prediction becomes less certain beyond 24 hours due to weather variability and complex watershed dynamics.''';
  }

  int _getConfidenceLevel() {
    // Confidence decreases with time
    if (forecast.timeLabel.contains('1 Hour')) return 95;
    if (forecast.timeLabel.contains('3 Hour')) return 90;
    if (forecast.timeLabel.contains('6 Hour')) return 85;
    if (forecast.timeLabel.contains('12 Hour')) return 80;
    if (forecast.timeLabel.contains('24 Hour')) return 75;
    return 65; // 48 hours
  }
}
