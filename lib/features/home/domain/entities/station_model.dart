class Station {
  final String name;
  final double latitude;
  final double longitude;
  final String location;
  final double baselineWaterLevel; // Normal water level in meters
  final double alertLevel; // Level 1 - Alert threshold
  final double alarmLevel; // Level 2 - Alarm threshold
  final double criticalLevel; // Level 3 - Critical threshold

  const Station({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.location,
    required this.baselineWaterLevel,
    required this.alertLevel,
    required this.alarmLevel,
    required this.criticalLevel,
  });

  // Get the current alert status based on water level
  String getAlertStatus(double currentLevel) {
    if (currentLevel >= criticalLevel) return 'Critical';
    if (currentLevel >= alarmLevel) return 'Alarm';
    if (currentLevel >= alertLevel) return 'Alert';
    return 'Normal';
  }

  // Get alert color based on current level
  int getAlertColor(double currentLevel) {
    if (currentLevel >= criticalLevel) return 0xFFD32F2F; // Red
    if (currentLevel >= alarmLevel) return 0xFFFF9800; // Orange
    if (currentLevel >= alertLevel) return 0xFFFFC107; // Amber
    return 0xFF4CAF50; // Green
  }

  // for comparing stations in the DropdownButton
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Station &&
          runtimeType == other.runtimeType &&
          name == other.name;

  @override
  int get hashCode => name.hashCode;
}