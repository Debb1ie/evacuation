import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../application/water_level_provider.dart';
import '../../../profile/application/settings_view_model.dart';
import '../../../home/application/station_provider.dart';
import '../../../../core/widgets/app_card.dart';

/// Visualizes the last hour of flood levels (six 10-min samples) using a line chart.
class FloodAlertCard extends StatelessWidget {
  const FloodAlertCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WaterLevelProvider>();
    final settings = context.watch<SettingsViewModel>();
    final stationProvider = context.watch<StationProvider>();

    Widget chartContent;
    if (provider.isLoading) {
      chartContent = const Center(child: CircularProgressIndicator());
    } else if (provider.error != null) {
      chartContent = Center(child: Text(provider.error!));
    } else if (provider.points.isEmpty) {
      chartContent = const Center(child: Text('No data available'));
    } else {
      final spots = List.generate(provider.points.length, (i) {
        final p = provider.points[i];
        return FlSpot(i.toDouble(), p.level);
      });
      final levels = provider.points.map((p) => p.level);
      final minLevel = levels.reduce(math.min);
      final maxLevel = levels.reduce(math.max);
      
      // Get current station alert levels for context
      final station = stationProvider.selectedStation;
      final alertLevel = station.alertLevel;
      final alarmLevel = station.alarmLevel;
      final criticalLevel = station.criticalLevel;
      
      // Calculate a meaningful Y-axis range that includes alert levels when relevant
      final allLevels = [minLevel, maxLevel, alertLevel, alarmLevel, criticalLevel];
      final contextualMin = allLevels.where((level) => level <= maxLevel + 2).reduce(math.min);
      final contextualMax = allLevels.where((level) => level >= minLevel - 2).reduce(math.max);
      
      final levelRange = contextualMax - contextualMin;
      final padding = levelRange > 0 ? levelRange * 0.15 : 0.5; // 15% padding
      final minY = math.max(0, contextualMin - padding);
      final maxY = contextualMax + padding;
      
      // Ensure minimum range for visibility
      final effectiveMinY = maxY - minY < 1.0 ? math.max(0, maxY - 1.0) : minY;
      final effectiveMaxY = maxY - minY < 1.0 ? minY + 1.0 : maxY;

      // Create alert level lines if they're within the visible range
      final alertLines = <HorizontalLine>[];
      if (alertLevel >= effectiveMinY && alertLevel <= effectiveMaxY) {
        alertLines.add(HorizontalLine(
          y: alertLevel,
          color: const Color(0xFFFFC107),
          strokeWidth: 2,
          dashArray: [5, 5],
        ));
      }
      if (alarmLevel >= effectiveMinY && alarmLevel <= effectiveMaxY) {
        alertLines.add(HorizontalLine(
          y: alarmLevel,
          color: const Color(0xFFFF9800),
          strokeWidth: 2,
          dashArray: [5, 5],
        ));
      }
      if (criticalLevel >= effectiveMinY && criticalLevel <= effectiveMaxY) {
        alertLines.add(HorizontalLine(
          y: criticalLevel,
          color: const Color(0xFFD32F2F),
          strokeWidth: 2,
          dashArray: [5, 5],
        ));
      }

      chartContent = LineChart(
        LineChartData(
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              axisNameWidget: Align(
                alignment: Alignment.topCenter,
                child: RotatedBox(
                  quarterTurns: 4,
                  child: Text(
                    'Water Level (meters)',
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(fontSize: 11),
                  ),
                ),
              ),
              axisNameSize: 22,
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: math.max(0.5, (effectiveMaxY - effectiveMinY) / 4), // Show about 4-5 labels
                getTitlesWidget: (value, meta) => Text(
                  value.toStringAsFixed(1),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              axisNameWidget: Text('Time',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(fontSize: 11)),
              axisNameSize: 24,
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 32,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= provider.points.length) {
                    return const SizedBox.shrink();
                  }
                  final dt = provider.points[index].time.toLocal();
                  final textStyle = Theme.of(context).textTheme.labelSmall;

                  if (settings.timeFormat24h) {
                    final label =
                        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                    return Text(
                      label,
                      textAlign: TextAlign.center,
                      style: textStyle,
                    );
                  }

                  final timeOfDay = TimeOfDay.fromDateTime(dt);
                  final hour = timeOfDay.hourOfPeriod == 0
                      ? 12
                      : timeOfDay.hourOfPeriod;
                  final suffix =
                      timeOfDay.period == DayPeriod.am ? 'AM' : 'PM';
                  final label =
                      '${hour.toString().padLeft(2, '0')}:${timeOfDay.minute.toString().padLeft(2, '0')}';

                  const fallbackFontSize = 10.0;
                  final baseFontSize = textStyle?.fontSize ?? fallbackFontSize;
                  final labelStyle = (textStyle ?? const TextStyle()).copyWith(
                    fontSize: baseFontSize * 0.85,
                  );
                  final suffixStyle = labelStyle.copyWith(
                    fontSize: labelStyle.fontSize != null
                        ? labelStyle.fontSize! * 0.7
                        : baseFontSize * 0.6,
                  );

                  return Text.rich(
                    TextSpan(
                      text: label,
                      style: labelStyle,
                      children: [
                        TextSpan(text: ' $suffix', style: suffixStyle),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  );
                },
              ),
            ),
            rightTitles: const AxisTitles(),
            topTitles: const AxisTitles(),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.3,
              color: Theme.of(context).primaryColor,
              barWidth: 3,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                  radius: 4,
                  color: Theme.of(context).primaryColor,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).primaryColor.withOpacity(0.3),
                    Theme.of(context).primaryColor.withOpacity(0.1),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: math.max(0.5, (effectiveMaxY - effectiveMinY) / 4),
            getDrawingHorizontalLine: (value) => FlLine(
              color: Theme.of(context).dividerColor.withOpacity(0.2),
              strokeWidth: 1,
            ),
          ),
          extraLinesData: ExtraLinesData(horizontalLines: alertLines),
          minY: effectiveMinY.toDouble(),
          maxY: effectiveMaxY.toDouble(),
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.water,
                color: Theme.of(context).primaryColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Water Level Monitor',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              const Spacer(),
              if (provider.points.isNotEmpty) ...[
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Color(stationProvider.selectedStation.getAlertColor(provider.points.last.level)).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Color(stationProvider.selectedStation.getAlertColor(provider.points.last.level)).withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      stationProvider.selectedStation.getAlertStatus(provider.points.last.level),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Color(stationProvider.selectedStation.getAlertColor(provider.points.last.level)),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                'Last hour',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
                ),
              ),
            ],
          ),
          if (provider.points.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Current: ${provider.points.last.level.toStringAsFixed(2)}m at ${stationProvider.selectedStation.name}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.8),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(height: 200, child: chartContent),
        ],
      ),
    );
  }
}
