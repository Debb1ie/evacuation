import 'package:flutter/material.dart';

class WeatherInfoPage extends StatelessWidget {
  const WeatherInfoPage({super.key});

  static final List<_WeatherInfoItem> _items = [
    const _WeatherInfoItem(
      name: 'Temperature',
      variable: 'temperature_2m',
      description:
          'Air temperature two meters above ground. Values are in °C (or °F if converted) and typically range from −50 to 50, though extremes are possible.',
      icon: Icons.thermostat_outlined,
      color: Color(0xFFFFA726),
    ),
    const _WeatherInfoItem(
      name: 'Precipitation',
      variable: 'precipitation',
      description:
          'Hourly total of rain and snow expressed as liquid water in millimetres. Values are always ≥ 0 and most events fall between 0 and 20 mm per hour.',
      icon: Icons.umbrella_outlined,
      color: Color(0xFF7E57C2),
    ),
    const _WeatherInfoItem(
      name: 'Humidity',
      variable: 'relative_humidity_2m',
      description:
          'Percentage of water vapour relative to saturation at two metres. Expressed in %, bounded between 0 and 100.',
      icon: Icons.water_drop_outlined,
      color: Color(0xFF2196F3),
    ),
    const _WeatherInfoItem(
      name: 'Wind Speed',
      variable: 'wind_speed_10m',
      description:
          'Mean horizontal wind speed measured ten metres above ground in m/s (convertible to km/h, mph, knots). Non-negative; severe storms routinely exceed 20 m/s.',
      icon: Icons.air,
      color: Color(0xFF26C6DA),
    ),
    const _WeatherInfoItem(
      name: 'Wind Direction',
      variable: 'wind_direction_10m',
      description:
          'Compass bearing the wind blows from at ten metres above ground. Reported in degrees (0–360), where 0 indicates wind from the north.',
      icon: Icons.navigation_outlined,
      color: Color(0xFF26A69A),
    ),
    const _WeatherInfoItem(
      name: 'Wind Gusts',
      variable: 'wind_gusts_10m',
      description:
          'Highest wind speed recorded in the past hour at ten metres, expressed in m/s. Gusts commonly exceed the sustained speed by 20–40%.',
      icon: Icons.air_sharp,
      color: Color(0xFF42A5F5),
    ),
    const _WeatherInfoItem(
      name: 'Dew Point',
      variable: 'dew_point_2m',
      description:
          'Temperature at which the air reaches saturation at two metres. Values are in °C and typically remain at or below the air temperature; values close to the air temperature indicate high humidity.',
      icon: Icons.water_outlined,
      color: Color(0xFF00ACC1),
    ),
    const _WeatherInfoItem(
      name: 'Cloud Cover',
      variable: 'cloud_cover',
      description:
          'Fraction of the sky covered by clouds, reported in %. Ranges from 0 (clear) to 100 (overcast).',
      icon: Icons.cloud_outlined,
      color: Color(0xFF90CAF9),
    ),
    const _WeatherInfoItem(
      name: 'Pressure',
      variable: 'pressure_msl',
      description:
          'Atmospheric pressure reduced to mean sea level, measured in hPa (also known as mbar). Typical values range from 980 to 1030 hPa.',
      icon: Icons.compress,
      color: Color(0xFF43A047),
    ),
    const _WeatherInfoItem(
      name: 'Weather Code',
      variable: 'weathercode',
      description:
          'World Meteorological Organization (WMO) weather interpretation code describing conditions. Notable codes include 0 (clear), 1–3 (mostly clear to overcast), 45/48 (fog), 51/53/55 (light to dense drizzle), 56/57 (freezing drizzle), 61/63/65 (light to heavy rain), 66/67 (freezing rain), 71/73/75 (light to heavy snow), 77 (snow grains), 80/81/82 (light to violent rain showers), 85/86 (light/heavy snow showers), 95 (thunderstorm), 96/99 (thunderstorm with hail).',
      icon: Icons.cloud_circle,
      color: Color(0xFF8E24AA),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;
    final brightness = theme.brightness;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather Data Guide'),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: brightness == Brightness.dark
                ? [
                    colorScheme.surface,
                    colorScheme.surfaceVariant.withOpacity(0.4),
                  ]
                : [
                    colorScheme.surface,
                    colorScheme.secondaryContainer.withOpacity(0.25),
                  ],
          ),
        ),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          itemCount: _items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final item = _items[index];
            return _WeatherInfoCard(item: item);
          },
        ),
      ),
    );
  }
}

class _WeatherInfoItem {
  const _WeatherInfoItem({
    required this.name,
    required this.variable,
    required this.description,
    required this.icon,
    required this.color,
  });

  final String name;
  final String variable;
  final String description;
  final IconData icon;
  final Color color;

  String get fullTitle => '$name ($variable)';
}

class _WeatherInfoCard extends StatelessWidget {
  const _WeatherInfoCard({required this.item});

  final _WeatherInfoItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final backgroundGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        item.color.withOpacity(isDark ? 0.28 : 0.18),
        colorScheme.surface.withOpacity(isDark ? 0.8 : 0.95),
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: backgroundGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant.withOpacity(0.4),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(isDark ? 0.3 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        item.color,
                        item.color.withOpacity(0.75),
                      ],
                    ),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    item.icon,
                    size: 24,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.fullTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item.description,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

