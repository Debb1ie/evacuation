import 'package:flutter/material.dart';
import '../../../../core/widgets/app_card.dart';

/// Shows a simple multi-day weather forecast.
class ForecastCard extends StatelessWidget {
  const ForecastCard({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const days = [
      {'day': 'Today', 'temp': '27°C', 'icon': Icons.wb_sunny},
      {'day': 'Tomorrow', 'temp': '25°C', 'icon': Icons.cloud},
      {'day': 'Fri', 'temp': '26°C', 'icon': Icons.grain},
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Forecast',
            style:
                textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          for (final d in days)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(d['day'] as String, style: textTheme.bodyMedium),
                  Row(
                    children: [
                      Icon(d['icon'] as IconData, size: 20),
                      const SizedBox(width: 8),
                      Text(d['temp'] as String,
                          style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}