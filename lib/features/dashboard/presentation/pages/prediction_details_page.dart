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
            // Compact Header Card
            Container(
              width: double.infinity,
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
                  // Water Level and Status
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.water_drop,
                        color: forecast.statusColor,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${forecast.riverLevel} meters',
                            style: GoogleFonts.poppins(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: forecast.statusColor,
                            ),
                          ),
                          Text(
                            forecast.waterStatus,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: forecast.statusColor.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Compact Info Chips Row (Model, Station, Time Horizon)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildCompactInfoChip(
                        icon: Icons.access_time,
                        label: forecast.timeLabel,
                        isDarkMode: isDarkMode,
                      ),
                      _buildCompactInfoChip(
                        icon: Icons.model_training,
                        label: forecast.modelDetails?.name ?? forecast.modelDisplayName,
                        isDarkMode: isDarkMode,
                      ),
                      _buildCompactInfoChip(
                        icon: Icons.location_on,
                        label: forecast.stationName ?? 'N/A',
                        isDarkMode: isDarkMode,
                      ),
                      if (forecast.performanceMetrics?.horizon != null)
                        _buildCompactInfoChip(
                          icon: Icons.schedule,
                          label: 'Horizon: ${forecast.performanceMetrics!.horizon}',
                          isDarkMode: isDarkMode,
                          color: const Color(0xFF2E7D32),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Performance Metrics Cards (Prominent)
            _buildPerformanceMetricsCards(isDarkMode),

            const SizedBox(height: 12),

            // Model Architecture Details
            _buildSection(
              'Model Architecture',
              _getPredictionMethodology(),
              Icons.memory,
              isDarkMode,
            ),

            const SizedBox(height: 12),

            // Input Features
            _buildSection(
              'Input Features',
              _getInputFeatures(),
              Icons.sensors,
              isDarkMode,
            ),

            const SizedBox(height: 12),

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

  /// Build compact info chip for header
  Widget _buildCompactInfoChip({
    required IconData icon,
    required String label,
    required bool isDarkMode,
    Color? color,
  }) {
    final chipColor = color ?? (isDarkMode ? Colors.grey[700] : Colors.grey[300]);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: chipColor!.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: chipColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: chipColor,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isDarkMode ? Colors.grey[300] : Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }

  /// Build prominent performance metrics cards
  Widget _buildPerformanceMetricsCards(bool isDarkMode) {
    if (forecast.performanceMetrics == null) {
      return Container(
        padding: const EdgeInsets.all(20),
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
        child: Center(
          child: Text(
            'Performance metrics unavailable',
            style: GoogleFonts.poppins(
              color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
        ),
      );
    }

    final metrics = forecast.performanceMetrics!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header - more compact
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Icon(
                Icons.analytics,
                size: 18,
                color: const Color(0xFF2E7D32),
              ),
              const SizedBox(width: 8),
              Text(
                'Model Performance',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
            ],
          ),
        ),

        // Performance Metric Cards - reduced spacing
        _buildMetricCard(
          title: 'Mean Absolute Error',
          subtitle: 'MAE',
          value: metrics.mae.toStringAsFixed(4),
          unit: 'meters',
          description: 'Average prediction error',
          icon: Icons.straighten,
          isDarkMode: isDarkMode,
        ),
        const SizedBox(height: 8),
        _buildMetricCard(
          title: 'Root Mean Square Error',
          subtitle: 'RMSE',
          value: metrics.rmse.toStringAsFixed(4),
          unit: 'meters',
          description: 'Typical prediction variance',
          icon: Icons.square_foot,
          isDarkMode: isDarkMode,
        ),
        const SizedBox(height: 8),
        _buildMetricCard(
          title: 'Nash-Sutcliffe Efficiency',
          subtitle: 'NSE',
          value: metrics.nse.toStringAsFixed(4),
          unit: '',
          description: _interpretNSE(metrics.nse),
          icon: Icons.verified,
          isDarkMode: isDarkMode,
          isNSE: true,
          nseValue: metrics.nse,
        ),
      ],
    );
  }

  /// Build a single metric card
  Widget _buildMetricCard({
    required String title,
    required String subtitle,
    required String value,
    required String unit,
    required String description,
    required IconData icon,
    required bool isDarkMode,
    bool isNSE = false,
    double? nseValue,
  }) {
    // Color based on NSE value
    Color metricColor = const Color(0xFF2E7D32);
    if (isNSE && nseValue != null) {
      if (nseValue > 0.75) {
        metricColor = const Color(0xFF4CAF50); // Excellent - Green
      } else if (nseValue > 0.65) {
        metricColor = const Color(0xFF8BC34A); // Very good - Light green
      } else if (nseValue > 0.50) {
        metricColor = const Color(0xFFFFC107); // Good - Amber
      } else if (nseValue > 0.00) {
        metricColor = const Color(0xFFFF9800); // Acceptable - Orange
      } else {
        metricColor = const Color(0xFFF44336); // Needs improvement - Red
      }
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: metricColor.withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: metricColor.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon - smaller
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: metricColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: metricColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Subtitle (MAE, RMSE, NSE)
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: metricColor,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                // Title
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 6),
                // Value
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value,
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: metricColor,
                      ),
                    ),
                    if (unit.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Text(
                        unit,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                // Description
                Text(
                  description,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: isDarkMode ? Colors.grey[500] : Colors.grey[500],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getPredictionMethodology() {
    if (forecast.modelDetails == null) {
      return 'Model information is currently unavailable. Please check your internet connection and try refreshing.';
    }

    final model = forecast.modelDetails!;
    final components = model.components.map((c) => '• $c').join('\n');

    return '''Model: ${model.name}

${model.description}

Architecture Components:
$components

This model analyzes 72 hours of historical data from 5 monitoring stations along the Marikina River, incorporating water levels, weather conditions, and environmental factors to generate accurate predictions.''';
  }

  String _interpretNSE(double nse) {
    if (nse > 0.75) return 'Excellent model performance (>0.75)';
    if (nse > 0.65) return 'Very good model performance (0.65-0.75)';
    if (nse > 0.50) return 'Good model performance (0.50-0.65)';
    if (nse > 0.00) return 'Acceptable model performance (0.00-0.50)';
    return 'Model needs improvement for this station (<0.00)';
  }

  String _getInputFeatures() {
    return '''Input Features (10 measurements):

• Water level - Current river water level
• Temperature (2m) - Ambient air temperature
• Relative humidity (2m) - Moisture in the air
• Dew point (2m) - Temperature at which water condenses
• Rainfall - Precipitation measurements
• Wind speed (10m) - Wind velocity at 10 meters
• Surface pressure - Atmospheric pressure
• Wind gusts (10m) - Peak wind speeds
• Wind direction (10m) - Direction of wind flow
• Cloud cover - Sky coverage percentage

These real-time measurements are collected hourly from monitoring stations and weather APIs, providing comprehensive environmental context for accurate water level predictions.''';
  }
}
