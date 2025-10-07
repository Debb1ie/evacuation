import 'package:flutter/material.dart';

class WeatherInfoPage extends StatelessWidget {
  const WeatherInfoPage({super.key});

  static final List<_WeatherInfoItem> _items = [
    const _WeatherInfoItem(
      title: 'Temperature (temperature_2m)',
      subtitle:
          'Air temperature two meters above ground. Values are in °C (or °F if converted) and typically range from −50 to 50, though extremes are possible.',
    ),
    const _WeatherInfoItem(
      title: 'Precipitation (precipitation)',
      subtitle:
          'Hourly total of rain and snow expressed as liquid water in millimetres. Values are always ≥ 0 and most events fall between 0 and 20 mm per hour.',
    ),
    const _WeatherInfoItem(
      title: 'Humidity (relative_humidity_2m)',
      subtitle:
          'Percentage of water vapour relative to saturation at two metres. Expressed in %, bounded between 0 and 100.',
    ),
    const _WeatherInfoItem(
      title: 'Wind Speed (wind_speed_10m)',
      subtitle:
          'Mean horizontal wind speed measured ten metres above ground in m/s (convertible to km/h, mph, knots). Non-negative; severe storms routinely exceed 20 m/s.',
    ),
    const _WeatherInfoItem(
      title: 'Wind Direction (wind_direction_10m)',
      subtitle:
          'Compass bearing the wind blows from at ten metres above ground. Reported in degrees (0–360), where 0 indicates wind from the north.',
    ),
    const _WeatherInfoItem(
      title: 'Wind Gusts (wind_gusts_10m)',
      subtitle:
          'Highest wind speed recorded in the past hour at ten metres, expressed in m/s. Gusts commonly exceed the sustained speed by 20–40%.',
    ),
    const _WeatherInfoItem(
      title: 'Dew Point (dew_point_2m)',
      subtitle:
          'Temperature at which the air reaches saturation at two metres. Values are in °C and typically remain at or below the air temperature; values close to the air temperature indicate high humidity.',
    ),
    const _WeatherInfoItem(
      title: 'Cloud Cover (cloud_cover)',
      subtitle:
          'Fraction of the sky covered by clouds, reported in %. Ranges from 0 (clear) to 100 (overcast).',
    ),
    const _WeatherInfoItem(
      title: 'Pressure (pressure_msl)',
      subtitle:
          'Atmospheric pressure reduced to mean sea level, measured in hPa (also known as mbar). Typical values range from 980 to 1030 hPa.',
    ),
    const _WeatherInfoItem(
      title: 'Weather Code (weathercode)',
      subtitle:
          'World Meteorological Organization (WMO) weather interpretation code describing conditions. Notable codes include 0 (clear), 1–3 (mostly clear to overcast), 45/48 (fog), 51/53/55 (light to dense drizzle), 56/57 (freezing drizzle), 61/63/65 (light to heavy rain), 66/67 (freezing rain), 71/73/75 (light to heavy snow), 77 (snow grains), 80/81/82 (light to violent rain showers), 85/86 (light/heavy snow showers), 95 (thunderstorm), 96/99 (thunderstorm with hail).',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather Data Guide'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = _items[index];
          return Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.outlineVariant,
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.subtitle,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _WeatherInfoItem {
  const _WeatherInfoItem({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;
}

