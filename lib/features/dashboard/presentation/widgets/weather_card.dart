import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:marikina_flood_forecast/core/conversions.dart';
import 'package:marikina_flood_forecast/features/home/application/station_provider.dart';
import 'package:marikina_flood_forecast/features/home/domain/entities/station_model.dart';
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
          // Header with station and change button
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                color: Theme.of(context).primaryColor,
                size: 20,
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  provider.selectedStation.name,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ),
              // Dropdown for station selection
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).dividerColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Station>(
                    value: provider.selectedStation,
                    isDense: true,
                    style: Theme.of(context).textTheme.bodyMedium,
                    icon: const Icon(Icons.keyboard_arrow_down, size: 20),
                    items: provider.stations.map<DropdownMenuItem<Station>>((Station station) {
                      return DropdownMenuItem<Station>(
                        value: station,
                        child: Text(
                          station.name,
                          style: const TextStyle(fontSize: 14),
                        ),
                      );
                    }).toList(),
                    onChanged: (Station? newStation) {
                      if (newStation != null) {
                        context.read<StationProvider>().selectStation(newStation);
                        context.read<WaterLevelProvider>().updateStation(newStation.name);
                      }
                    },
                  ),
                ),
              ),

            ],
          ),
          const SizedBox(height: 20.0),
          
          // Main weather display
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  WeatherCodeUtils.color(weather.weatherCode).withOpacity(0.1),
                  WeatherCodeUtils.color(weather.weatherCode).withOpacity(0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: WeatherCodeUtils.color(weather.weatherCode).withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                // Temperature and status
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        UnitConverter.temperatureDisplay(
                          weather.temperature,
                          settings.temperatureUnit,
                        ),
                        style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: WeatherCodeUtils.color(weather.weatherCode),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        WeatherCodeUtils.description(weather.weatherCode),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: WeatherCodeUtils.color(weather.weatherCode),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Weather icon
                Icon(
                  WeatherCodeUtils.icon(weather.weatherCode),
                  size: 80,
                  color: WeatherCodeUtils.color(weather.weatherCode),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Weather details in a grid
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Theme.of(context).dividerColor.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildWeatherMetric(
                    context,
                    Icons.water_drop_outlined,
                    'Humidity',
                    '${weather.humidity}%',
                  ),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: Theme.of(context).dividerColor.withOpacity(0.3),
                ),
                Expanded(
                  child: _buildWeatherMetric(
                    context,
                    Icons.air,
                    'Wind',
                    UnitConverter.windSpeedDisplay(weather.windSpeed, settings.windSpeedUnit),
                  ),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: Theme.of(context).dividerColor.withOpacity(0.3),
                ),
                Expanded(
                  child: _buildWeatherMetric(
                    context,
                    Icons.umbrella_outlined,
                    'Rain',
                    UnitConverter.precipitationDisplay(weather.precipitation, settings.precipitationUnit),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherMetric(BuildContext context, IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(
          icon,
          size: 20,
          color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
