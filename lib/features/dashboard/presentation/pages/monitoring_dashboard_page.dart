import 'package:flutter/material.dart';
import '../widgets/widgets.dart';
import '../widgets/forecast_card_improved.dart' as improved;

/// Weather and flood monitoring dashboard displayed in the second tab.
class MonitoringDashboardPage extends StatelessWidget {
  const MonitoringDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : Colors.grey[50],
      appBar: AppBar(
        title: const Text('Monitoring Dashboard'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Current Weather Section
            const WeatherCard(),
            const SizedBox(height: 20),
            
            // Flood Alert Section
            const FloodAlertCard(),
            // Data source label for FloodAlertCard
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 12, right: 12),
              child: Text(
                'Data Source: PAGASA-MMDA Stations',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
                textAlign: TextAlign.left,
              ),
            ),
            const SizedBox(height: 20),
            
            // Weather Forecast Section (Improved)
            const improved.ForecastCard(),
          ],
        ),
      ),
    );
  }
}