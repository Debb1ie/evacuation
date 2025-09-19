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

class _ForecastPeriodTile extends StatefulWidget {
  const _ForecastPeriodTile({
    required this.period,
    required this.settings,
    required this.showDivider,
  });

  final ForecastPeriod period;
  final SettingsViewModel settings;
  final bool showDivider;

  @override
  State<_ForecastPeriodTile> createState() => _ForecastPeriodTileState();
}

class _ForecastPeriodTileState extends State<_ForecastPeriodTile> {
  DateTime? _selectedTimestamp;

  @override
  void initState() {
    super.initState();
    _selectedTimestamp = _initialTimestamp(widget.period.hourlyEntries);
  }

  @override
  void didUpdateWidget(covariant _ForecastPeriodTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final entries = widget.period.hourlyEntries;
    if (_selectedTimestamp == null) {
      final initial = _initialTimestamp(entries);
      if (initial != null) {
        setState(() => _selectedTimestamp = initial);
      }
      return;
    }

    final stillExists = entries.any(
      (entry) => entry.timestamp.isAtSameMomentAs(_selectedTimestamp!),
    );
    if (!stillExists) {
      final fallback = _initialTimestamp(entries);
      if (fallback != null && !fallback.isAtSameMomentAs(_selectedTimestamp!)) {
        setState(() => _selectedTimestamp = fallback);
      }
    }
  }

  DateTime? _initialTimestamp(List<ForecastHourlyEntry> entries) {
    if (entries.isEmpty) return null;
    final upcoming = widget.period.nearestUpcomingEntry();
    if (upcoming != null) return upcoming.timestamp;
    return entries.first.timestamp;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final entries = widget.period.hourlyEntries;

    ForecastHourlyEntry? selectedEntry;
    if (_selectedTimestamp != null) {
      selectedEntry = widget.period.entryAt(_selectedTimestamp!);
    }
    selectedEntry ??= widget.period.nearestUpcomingEntry();
    selectedEntry ??= entries.isNotEmpty ? entries.first : null;

    final selectedWeatherCode = selectedEntry?.weatherCode ?? widget.period.weatherCode;
    final iconColor = WeatherCodeUtils.color(selectedWeatherCode);
    final description = WeatherCodeUtils.description(selectedWeatherCode);

    final temperatureValue = selectedEntry?.temperature ?? widget.period.averageTemperature;
    final temperatureDisplay = UnitConverter.temperatureDisplay(
      temperatureValue,
      widget.settings.temperatureUnit,
    );

    final highTemp = UnitConverter.temperatureDisplay(
      widget.period.maxTemperature,
      widget.settings.temperatureUnit,
    );
    final lowTemp = UnitConverter.temperatureDisplay(
      widget.period.minTemperature,
      widget.settings.temperatureUnit,
    );

    final humidityValue = selectedEntry?.humidity ?? widget.period.humidity;
    final humidityDisplay = '${humidityValue.round()}%';

    final dewPointValue = selectedEntry?.dewPoint ?? widget.period.dewPoint;
    final dewPointDisplay = dewPointValue > 0 ? UnitConverter.dewPointDisplay(
      dewPointValue,
      widget.settings.temperatureUnit,
    ) : 'N/A';

    final windValue = selectedEntry?.windSpeed ?? widget.period.windSpeed;
    final windDisplay = UnitConverter.windSpeedDisplay(
      windValue,
      widget.settings.windSpeedUnit,
    );

    final windDirectionValue = selectedEntry?.windDirection ?? widget.period.windDirection;
    final windDirectionDisplay = windDirectionValue > 0 ? UnitConverter.windDirectionDisplay(windDirectionValue) : 'N/A';

    final windGustsValue = selectedEntry?.windGusts ?? widget.period.windGusts;
    final windGustsDisplay = windGustsValue > 0 ? UnitConverter.windSpeedDisplay(
      windGustsValue,
      widget.settings.windSpeedUnit,
    ) : 'N/A';

    final cloudCoverValue = selectedEntry?.cloudCover ?? widget.period.cloudCover;
    final cloudCoverDisplay = UnitConverter.cloudCoverDisplay(cloudCoverValue);

    final precipitationValue = selectedEntry?.precipitation ?? widget.period.precipitation;
    final precipitationDisplay = UnitConverter.precipitationDisplay(
      precipitationValue,
      widget.settings.precipitationUnit,
    );

    final pressureValue = selectedEntry?.pressure ?? widget.period.pressure;
    final pressureDisplay = UnitConverter.pressureDisplay(
      pressureValue,
      widget.settings.pressureUnit,
    );

    final selectedTimestamp = selectedEntry?.timestamp;
    return Padding(
      padding: EdgeInsets.only(bottom: widget.showDivider ? 12 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                WeatherCodeUtils.icon(selectedWeatherCode),
                size: 28,
                color: iconColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.period.dayLabel,
                      style: textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'High / Low: $highTemp / $lowTemp',
                      style: textTheme.bodySmall?.copyWith(
                        color: textTheme.bodySmall?.color?.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    temperatureDisplay,
                    style: textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cloud_outlined,
                        size: 14,
                        color: textTheme.bodySmall?.color?.withOpacity(0.7),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        cloudCoverDisplay,
                        style: textTheme.bodySmall?.copyWith(
                          color: textTheme.bodySmall?.color?.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          if (entries.isNotEmpty) ...[
            const SizedBox(height: 8),
            _HourDropdown(
              entries: entries,
              selected: selectedTimestamp,
              onChanged: (value) {
                if (value == null) return;
                setState(() => _selectedTimestamp = value);
              },
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _ForecastMetric(
                icon: Icons.thermostat_outlined,
                label: 'Temperature',
                value: temperatureDisplay,
              ),
              _ForecastMetric(
                icon: Icons.water_drop_outlined,
                label: 'Humidity',
                value: humidityDisplay,
              ),
              _ForecastMetric(
                icon: Icons.water_outlined,
                label: 'Dew Point',
                value: dewPointDisplay,
              ),
              _ForecastMetric(
                icon: Icons.air,
                label: 'Wind',
                value: windDisplay,
              ),
              _ForecastMetric(
                icon: Icons.navigation_outlined,
                label: 'Wind Dir.',
                value: windDirectionDisplay.split(' ')[0], // Show only direction
              ),
              _ForecastMetric(
                icon: Icons.air_sharp,
                label: 'Wind Gusts',
                value: windGustsDisplay,
              ),
              _ForecastMetric(
                icon: Icons.cloud_outlined,
                label: 'Cloud Cover',
                value: cloudCoverDisplay,
              ),
              _ForecastMetric(
                icon: Icons.umbrella_outlined,
                label: 'Precip.',
                value: precipitationDisplay,
              ),
              _ForecastMetric(
                icon: Icons.compress,
                label: 'Pressure',
                value: pressureDisplay,
              ),
            ],
          ),
          if (widget.showDivider)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Divider(),
            ),
        ],
      ),
    );
  }
}

class _HourDropdown extends StatelessWidget {
  const _HourDropdown({
    required this.entries,
    required this.selected,
    required this.onChanged,
  });

  final List<ForecastHourlyEntry> entries;
  final DateTime? selected;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final items = entries
        .map(
          (entry) => DropdownMenuItem<DateTime>(
            value: entry.timestamp,
            child: Text(TimeOfDay.fromDateTime(entry.timestamp).format(context)),
          ),
        )
        .toList();

    return Row(
      children: [
        Icon(Icons.schedule, size: 18, color: colorScheme.primary),
        const SizedBox(width: 8),
        DropdownButtonHideUnderline(
          child: DropdownButton<DateTime>(
            value: selected ?? entries.first.timestamp,
            items: items,
            onChanged: onChanged,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colorScheme.primary),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
              ),
              Text(
                value,
                style: theme.textTheme.bodySmall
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