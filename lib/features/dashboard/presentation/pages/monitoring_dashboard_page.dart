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
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Dashboard Information',
            onPressed: () => _showDashboardInfo(context),
          ),
        ],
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

  void _showDashboardInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) => const _DashboardInfoDialog(),
    );
  }
}

class _DashboardInfoDialog extends StatelessWidget {
  const _DashboardInfoDialog();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.info_outline, color: colorScheme.primary),
          const SizedBox(width: 12),
          const Text('Dashboard Information'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _InfoSection(
              title: 'Current Weather',
              icon: Icons.wb_sunny_outlined,
              color: Colors.orange,
              items: [
                _InfoItem(
                  label: 'Temperature',
                  description: 'Real-time air temperature from weather stations',
                  unit: '°C / °F',
                ),
                _InfoItem(
                  label: 'Humidity',
                  description: 'Relative humidity percentage in the air',
                  unit: '%',
                ),
                _InfoItem(
                  label: 'Wind Speed',
                  description: 'Current wind velocity measurements',
                  unit: 'km/h / mph',
                ),
                _InfoItem(
                  label: 'Precipitation',
                  description: 'Rainfall amount over the current period',
                  unit: 'mm / in',
                ),
              ],
            ),
            const SizedBox(height: 24),
            _InfoSection(
              title: 'Flood Alert Levels',
              icon: Icons.water_outlined,
              color: Colors.blue,
              items: [
                _InfoItem(
                  label: 'Water Level',
                  description: 'Real-time river water level measurements from monitoring stations',
                  unit: 'meters',
                ),
                _InfoItem(
                  label: 'Alert Level',
                  description: 'First threshold - increased monitoring recommended',
                  unit: 'Green zone',
                ),
                _InfoItem(
                  label: 'Alarm Level',
                  description: 'Second threshold - preparedness actions advised',
                  unit: 'Yellow zone',
                ),
                _InfoItem(
                  label: 'Critical Level',
                  description: 'Highest threshold - immediate action required',
                  unit: 'Red zone',
                ),
              ],
            ),
            const SizedBox(height: 24),
            _InfoSection(
              title: 'Weather Forecast',
              icon: Icons.cloud_outlined,
              color: Colors.purple,
              items: [
                _InfoItem(
                  label: 'Daily Forecasts',
                  description: 'Multi-day weather predictions with hourly breakdowns',
                  unit: 'Up to 7 days',
                ),
                _InfoItem(
                  label: 'Hourly Selection',
                  description: 'Detailed hourly weather data for each day',
                  unit: '24-hour cycle',
                ),
                _InfoItem(
                  label: 'Weather Conditions',
                  description: 'Sky conditions, precipitation probability, and weather patterns',
                  unit: 'Various metrics',
                ),
                _InfoItem(
                  label: 'Temperature Range',
                  description: 'Daily high/low temperatures and hourly variations',
                  unit: '°C / °F',
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.outline.withOpacity(0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.source_outlined, 
                           size: 20, 
                           color: colorScheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Data Sources',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '• PAGASA-MMDA Stations: Water level and weather data\n'
                    '• Open-Meteo API: Weather forecasting\n'
                    '• Real-time monitoring: Updated every 10 minutes\n'
                    '• Station network: Multiple monitoring points across the region',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.8),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<_InfoItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(width: 12),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: item,
        )),
      ],
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({
    required this.label,
    required this.description,
    required this.unit,
  });

  final String label;
  final String description;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  unit,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}