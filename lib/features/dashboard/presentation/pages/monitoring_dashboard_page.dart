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
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WeatherCard(),
            SizedBox(height: 16),
            FloodAlertCard(),
            SizedBox(height: 16),
            ForecastCard(),
          ],
        ),
      ),
    );
  }
}