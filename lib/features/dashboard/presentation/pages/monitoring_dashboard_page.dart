import 'package:flutter/material.dart';
import '../widgets/widgets.dart';

/// Weather and flood monitoring dashboard displayed in the second tab.
class MonitoringDashboardPage extends StatelessWidget {
  const MonitoringDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            const WeatherCard(),
            const SizedBox(height: 16),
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
            const SizedBox(height: 16),
            const ForecastCard(),
          ],
        ),
      ),
    );
  }
}