import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../application/water_level_provider.dart';
import '../../../../core/widgets/app_card.dart';

/// Visualizes the last hour of flood levels (six 10-min samples) using a line chart.
class FloodAlertCard extends StatelessWidget {
  const FloodAlertCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WaterLevelProvider>();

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
      final maxY = levels.reduce(math.max) + 0.5;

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
                interval: 5,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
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
                  final label =
                      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                  return Text(
                    label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall,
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
              isCurved: false,
              color: Colors.blue,
              dotData: FlDotData(show: true),
              belowBarData: BarAreaData(show: false),
            ),
          ],
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          minY: 0,
          maxY: maxY,
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Flood Alert',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              const Text('Last hour'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(height: 180, child: chartContent),
        ],
      ),
    );
  }
}
