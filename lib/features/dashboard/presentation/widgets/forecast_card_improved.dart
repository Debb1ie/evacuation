import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/conversions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../profile/application/settings_view_model.dart';
import '../../../home/application/station_provider.dart';
import '../../application/forecast_provider.dart';
import 'weather_code_utils.dart';

/// Improved forecast card with cleaner layout and expandable details
class ForecastCard extends StatelessWidget {
  const ForecastCard({super.key});

  @override
  Widget build(BuildContext context) {
    final forecastProvider = context.watch<ForecastProvider>();
    final stationProvider = context.watch<StationProvider>();
    final settings = context.watch<SettingsViewModel>();
    final textTheme = Theme.of(context).textTheme;
    
    // Sync forecast data with selected station
    WidgetsBinding.instance.addPostFrameCallback((_) {
      forecastProvider.syncWithStation(
        stationProvider.selectedStation,
        stationProvider.weatherVersion,
      );
    });
    
    final stationName = forecastProvider.station?.name ?? stationProvider.selectedStation.name;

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
                'Weather Forecast',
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

/// Simplified forecast tile with essential information and expandable details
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
  bool _isExpanded = false;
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

    final precipitationValue = selectedEntry?.precipitation ?? widget.period.precipitation;
    final precipitationDisplay = UnitConverter.precipitationDisplay(
      precipitationValue,
      widget.settings.precipitationUnit,
    );

    final humidityValue = selectedEntry?.humidity ?? widget.period.humidity;
    final windValue = selectedEntry?.windSpeed ?? widget.period.windSpeed;
    final selectedTimestamp = selectedEntry?.timestamp;

    return Container(
      margin: EdgeInsets.only(bottom: widget.showDivider ? 12 : 0),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.2),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            setState(() {
              _isExpanded = !_isExpanded;
            });
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Main forecast row
                Row(
                  children: [
                    // Weather icon with background
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: iconColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        WeatherCodeUtils.icon(selectedWeatherCode),
                        size: 28,
                        color: iconColor,
                      ),
                    ),
                    const SizedBox(width: 16),
                    
                    // Day and description
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.period.dayLabel,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            description,
                            style: textTheme.bodyMedium?.copyWith(
                              color: textTheme.bodyMedium?.color?.withOpacity(0.7),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'High / Low: $highTemp / $lowTemp',
                            style: textTheme.bodySmall?.copyWith(
                              color: textTheme.bodySmall?.color?.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    // Temperature and quick info
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          temperatureDisplay,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        // Quick weather info row
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.umbrella_outlined,
                              size: 14,
                              color: textTheme.bodySmall?.color?.withOpacity(0.6),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              precipitationDisplay,
                              style: textTheme.bodySmall?.copyWith(
                                color: textTheme.bodySmall?.color?.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    
                    const SizedBox(width: 8),
                    Icon(
                      _isExpanded ? Icons.expand_less : Icons.expand_more,
                      color: textTheme.bodyMedium?.color?.withOpacity(0.5),
                    ),
                  ],
                ),
                
                // Time picker for hourly entries
                if (entries.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _HourDropdown(
                    entries: entries,
                    selected: selectedTimestamp,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _selectedTimestamp = value);
                    },
                  ),
                ],
                
                // Expanded details
                if (_isExpanded) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        // First row of details
                        Row(
                          children: [
                            Expanded(
                              child: _QuickWeatherMetric(
                                icon: Icons.water_drop_outlined,
                                label: 'Humidity',
                                value: '${humidityValue.round()}%',
                                color: Colors.blue,
                              ),
                            ),
                            Expanded(
                              child: _QuickWeatherMetric(
                                icon: Icons.air,
                                label: 'Wind',
                                value: UnitConverter.windSpeedDisplay(
                                  windValue,
                                  widget.settings.windSpeedUnit,
                                ),
                                color: Colors.green,
                              ),
                            ),
                            Expanded(
                              child: _QuickWeatherMetric(
                                icon: Icons.cloud_outlined,
                                label: 'Clouds',
                                value: UnitConverter.cloudCoverDisplay(
                                  selectedEntry?.cloudCover ?? widget.period.cloudCover,
                                ),
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Second row of details
                        Row(
                          children: [
                            Expanded(
                              child: _QuickWeatherMetric(
                                icon: Icons.compress,
                                label: 'Pressure',
                                value: UnitConverter.pressureDisplay(
                                  selectedEntry?.pressure ?? widget.period.pressure,
                                  widget.settings.pressureUnit,
                                ),
                                color: Colors.orange,
                              ),
                            ),
                            Expanded(
                              child: _QuickWeatherMetric(
                                icon: Icons.water_outlined,
                                label: 'Dew Point',
                                value: (selectedEntry?.dewPoint ?? widget.period.dewPoint) > 0 
                                    ? UnitConverter.dewPointDisplay(
                                        selectedEntry?.dewPoint ?? widget.period.dewPoint,
                                        widget.settings.temperatureUnit,
                                      )
                                    : 'N/A',
                                color: Colors.cyan,
                              ),
                            ),
                            Expanded(
                              child: _QuickWeatherMetric(
                                icon: Icons.navigation_outlined,
                                label: 'Wind Dir.',
                                value: (selectedEntry?.windDirection ?? widget.period.windDirection) > 0 
                                    ? UnitConverter.windDirectionDisplay(
                                        selectedEntry?.windDirection ?? widget.period.windDirection,
                                      ).split(' ')[0]
                                    : 'N/A',
                                color: Colors.purple,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Clean weather metric widget for the forecast details
class _QuickWeatherMetric extends StatelessWidget {
  const _QuickWeatherMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 20,
            color: color,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: textTheme.bodyMedium?.color?.withOpacity(0.6),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_outlined,
            color: Theme.of(context).colorScheme.error,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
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

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'Unable to load forecast',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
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
    final items = entries.map((entry) {
      final timeString = '${entry.timestamp.hour.toString().padLeft(2, '0')}:00';
      return DropdownMenuItem<DateTime>(
        value: entry.timestamp,
        child: Text(timeString),
      );
    }).toList();

    return Row(
      children: [
        Icon(
          Icons.access_time,
          size: 16,
          color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6),
        ),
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