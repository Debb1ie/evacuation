import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/conversions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../profile/application/settings_view_model.dart';
import '../../application/forecast_provider.dart';
import '../pages/flood_forecast_page.dart';
import 'weather_code_utils.dart';

/// Displays a multi-day weather forecast fetched from [ForecastProvider].
class ForecastCard extends StatelessWidget {
  const ForecastCard({super.key});

  @override
  Widget build(BuildContext context) {
    final forecastProvider = context.watch<ForecastProvider>();
    final settings = context.watch<SettingsViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final stationName = forecastProvider.station?.name ?? 'Selected station';

    final showProgressBanner =
        forecastProvider.isLoading && forecastProvider.periods.isNotEmpty;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ForecastHeader(
            stationName: stationName,
            showBusyIndicator:
                forecastProvider.isLoading && forecastProvider.periods.isEmpty,
            onRefresh: forecastProvider.isLoading
                ? null
                : () => context.read<ForecastProvider>().refresh(),
          ),
          const SizedBox(height: 12),
          if (showProgressBanner)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(minHeight: 3),
            ),
          if (forecastProvider.error != null &&
              forecastProvider.periods.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ErrorBanner(
                message: forecastProvider.error!,
                onRetry: () => context.read<ForecastProvider>().refresh(),
              ),
            ),
          _ForecastBody(
            provider: forecastProvider,
            settings: settings,
            textTheme: textTheme,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const RiverForecastPage(),
                  ),
                );
              },
              icon: const Icon(Icons.timeline, size: 18),
              label: const Text('See River Forecast'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ForecastHeader extends StatelessWidget {
  const _ForecastHeader({
    required this.stationName,
    required this.showBusyIndicator,
    required this.onRefresh,
  });

  final String stationName;
  final bool showBusyIndicator;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final secondary = textTheme.bodySmall?.color?.withOpacity(0.8);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Forecast',
                style:
                    textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on_outlined, size: 14, color: secondary),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      stationName,
                      style: textTheme.bodySmall?.copyWith(color: secondary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showBusyIndicator)
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else
          IconButton(
            tooltip: 'Refresh forecast',
            icon: const Icon(Icons.refresh),
            onPressed: onRefresh,
          ),
      ],
    );
  }
}

class _ForecastBody extends StatelessWidget {
  const _ForecastBody({
    required this.provider,
    required this.settings,
    required this.textTheme,
  });

  final ForecastProvider provider;
  final SettingsViewModel settings;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    if (provider.isLoading && provider.periods.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (provider.error != null && provider.periods.isEmpty) {
      return _ErrorState(
        message: provider.error!,
        onRetry: () => context.read<ForecastProvider>().refresh(),
      );
    }

    final periods = provider.periods;
    if (periods.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'No forecast data available right now.',
          style: textTheme.bodyMedium,
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < periods.length; i++)
          _ForecastPeriodTile(
            period: periods[i],
            settings: settings,
            showDivider: i < periods.length - 1,
          ),
      ],
    );
  }
}

class _ForecastPeriodTile extends StatelessWidget {
  const _ForecastPeriodTile({
    required this.period,
    required this.settings,
    required this.showDivider,
  });

  final ForecastPeriod period;
  final SettingsViewModel settings;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final iconColor = WeatherCodeUtils.color(period.weatherCode);
    final description = WeatherCodeUtils.description(period.weatherCode);

    final averageTemp =
        UnitConverter.temperatureDisplay(period.averageTemperature, settings.temperatureUnit);
    final highTemp =
        UnitConverter.temperatureDisplay(period.maxTemperature, settings.temperatureUnit);
    final lowTemp =
        UnitConverter.temperatureDisplay(period.minTemperature, settings.temperatureUnit);
    final humidity = '${period.humidity.round()}%';
    final wind =
        UnitConverter.windSpeedDisplay(period.windSpeed, settings.windSpeedUnit);
    final precipitation = UnitConverter.precipitationDisplay(
        period.precipitation, settings.precipitationUnit);
    final pressure =
        UnitConverter.pressureDisplay(period.pressure, settings.pressureUnit);

    return Padding(
      padding: EdgeInsets.only(bottom: showDivider ? 12 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(WeatherCodeUtils.icon(period.weatherCode),
                  size: 28, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      period.dayLabel,
                      style: textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                averageTemp,
                style: textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _ForecastMetric(
                icon: Icons.thermostat_outlined,
                label: 'High / Low',
                value: '$highTemp / $lowTemp',
              ),
              _ForecastMetric(
                icon: Icons.water_drop_outlined,
                label: 'Humidity',
                value: humidity,
              ),
              _ForecastMetric(
                icon: Icons.air,
                label: 'Wind',
                value: wind,
              ),
              _ForecastMetric(
                icon: Icons.umbrella_outlined,
                label: 'Precip.',
                value: precipitation,
              ),
              _ForecastMetric(
                icon: Icons.speed,
                label: 'Pressure',
                value: pressure,
              ),
            ],
          ),
          if (showDivider)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Divider(),
            ),
        ],
      ),
    );
  }
}

class _ForecastMetric extends StatelessWidget {
  const _ForecastMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final background = colorScheme.primary.withOpacity(0.08);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: colorScheme.primary),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall,
              ),
              Text(
                value,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: textTheme.bodyMedium),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Try again'),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.error;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall,
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}