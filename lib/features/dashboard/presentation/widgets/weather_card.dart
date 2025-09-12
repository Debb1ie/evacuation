import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:marikina_flood_forecast/features/home/application/station_provider.dart';

import '../../../../core/widgets/app_card.dart';

/// Displays current weather conditions using data from [StationProvider].
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StationProvider>();

    if (provider.isLoading) {
      return const AppCard(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (provider.errorMessage != null) {
      return AppCard(
        child: Center(child: Text(provider.errorMessage!)),
      );
    }

    final weather = provider.weatherData;
    if (weather == null) {
      return const AppCard(
        child: Center(child: Text('No weather data available')),
      );
    }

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
                'Precipitation: ${weather.precipitation.toStringAsFixed(1)} mm',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                '${weather.temperature.toStringAsFixed(1)}°C',
                style: Theme.of(context)
                    .textTheme
                    .displaySmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Humidity: ${weather.humidity}%\nWind: ${weather.windSpeed.toStringAsFixed(1)} km/h',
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