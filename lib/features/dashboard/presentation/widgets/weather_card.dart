import 'package:flutter/material.dart';
import '../../../../core/widgets/app_card.dart';

/// Displays current weather conditions using mocked data.
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current Weather',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Sunny',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                '27°C',
                style: Theme.of(context)
                    .textTheme
                    .displaySmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Humidity: 82%\nWind: 12 km/h',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const Icon(Icons.wb_sunny, size: 64, color: Colors.orange),
        ],
      ),
    );
  }
}