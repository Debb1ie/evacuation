import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:marikina_flood_forecast/core/conversions.dart';
import 'package:marikina_flood_forecast/features/home/application/station_provider.dart';
import 'package:marikina_flood_forecast/features/home/presentation/widgets/station_search_delegate.dart';
import 'package:marikina_flood_forecast/features/profile/application/settings_view_model.dart';
import '../../application/water_level_provider.dart';

import '../../../../core/widgets/app_card.dart';
import 'weather_code_utils.dart';

/// Displays current weather conditions using data from [StationProvider].
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StationProvider>();
    final settings = context.watch<SettingsViewModel>();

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
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_outlined),
              const SizedBox(width: 8.0),
              Text(
                provider.selectedStation.name,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              TextButton(
                onPressed: () async {
                  final result = await showSearch(
                    context: context,
                    delegate: StationSearchDelegate(
                      allStations: provider.stations,
                    ),
                  );

                  if (result != null) {
                    if (!context.mounted) return;
                    context.read<StationProvider>().selectStation(result);
                    context
                        .read<WaterLevelProvider>()
                        .updateStation(result.name);
                  }
                },
                child: const Text('Change'),
              )
            ],
          ),
          const SizedBox(height: 16.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 3,
                child: Column(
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
                      UnitConverter.temperatureDisplay(
                        weather.temperature,
                        settings.temperatureUnit,
                      ),
                      style: Theme.of(context)
                          .textTheme
                          .displaySmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Humidity: ${weather.humidity}%',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    Text(
                      'Wind: ${UnitConverter.windSpeedDisplay(weather.windSpeed, settings.windSpeedUnit)}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    Text(
                      'Precipitation: ${UnitConverter.precipitationDisplay(weather.precipitation, settings.precipitationUnit)}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    Icon(WeatherCodeUtils.icon(weather.weatherCode),
                        size: 64,
                        color: WeatherCodeUtils.color(weather.weatherCode)),
                    const SizedBox(height: 4),
                    Text(
                      WeatherCodeUtils.description(weather.weatherCode),
                      style: Theme.of(context).textTheme.titleSmall,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              )
            ],
          ),
        ],
      ),
    );
  }
}
