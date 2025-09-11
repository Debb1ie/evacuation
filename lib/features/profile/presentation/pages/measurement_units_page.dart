import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:marikina_flood_forecast/features/profile/application/settings_view_model.dart';

class MeasurementUnitsPage extends StatelessWidget {
  const MeasurementUnitsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Measurement Units'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: Theme.of(context).textTheme.bodyLarge?.color),
      ),
      body: Consumer<SettingsViewModel>(
        builder: (context, model, child) {
          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              _buildUnitSection<TemperatureUnit>(
                context: context,
                title: 'Temperature Units',
                currentValue: model.temperatureUnit,
                allValues: TemperatureUnit.values,
                onSelected: (unit) => model.setTemperatureUnit(unit as TemperatureUnit),
                displayNames: { 
                  TemperatureUnit.celsius: 'celsius', 
                  TemperatureUnit.fahrenheit: 'fahrenheit' 
                },
              ),
              _buildUnitSection<WindSpeedUnit>(
                context: context,
                title: 'Wind speed Units',
                currentValue: model.windSpeedUnit,
                allValues: WindSpeedUnit.values,
                onSelected: (unit) => model.setWindSpeedUnit(unit as WindSpeedUnit),
                displayNames: { 
                  WindSpeedUnit.kmh: 'km/h', 
                  WindSpeedUnit.ms: 'm/s', 
                  WindSpeedUnit.knots: 'knots'
                },
              ),
              _buildUnitSection<PressureUnit>(
                context: context,
                title: 'Pressure Units',
                currentValue: model.pressureUnit,
                allValues: PressureUnit.values,
                onSelected: (unit) => model.setPressureUnit(unit as PressureUnit),
                displayNames: {
                  PressureUnit.hpa: 'hPa',
                  PressureUnit.inches: 'inches',
                  PressureUnit.kpa: 'kPa',
                  PressureUnit.mm: 'mm'
                },
              ),
              _buildUnitSection<PrecipitationUnit>(
                context: context,
                title: 'Precipitation Units',
                currentValue: model.precipitationUnit,
                allValues: PrecipitationUnit.values,
                onSelected: (unit) => model.setPrecipitationUnit(unit as PrecipitationUnit),
                displayNames: {
                  PrecipitationUnit.millimeters: 'Millimeters',
                  PrecipitationUnit.inches: 'Inches'
                },
              ),
              _buildUnitSection<DistanceUnit>(
                context: context,
                title: 'Distance Units',
                currentValue: model.distanceUnit,
                allValues: DistanceUnit.values,
                onSelected: (unit) => model.setDistanceUnit(unit as DistanceUnit),
                displayNames: {
                  DistanceUnit.kilometers: 'Kilometers',
                  DistanceUnit.miles: 'Miles'
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildUnitSection<T>({ 
    required BuildContext context,
    required String title,
    required T currentValue,
    required List<T> allValues,
    required Map<T, String> displayNames,
    required Function(T) onSelected,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12.0,
            runSpacing: 12.0,
            children: allValues.map((unit) {
              final isSelected = currentValue == unit;
              return ChoiceChip(
                label: Text(displayNames[unit]!),
                selected: isSelected,
                onSelected: (_) => onSelected(unit),
                backgroundColor: Theme.of(context).chipTheme.backgroundColor,
                selectedColor: Colors.green,
                labelStyle: TextStyle(
                  color: isSelected 
                    ? Colors.white 
                    : Theme.of(context).textTheme.bodyLarge?.color,
                  fontWeight: FontWeight.bold,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: Colors.transparent),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
