class Station {
  final String name;
  final double latitude;
  final double longitude;

  const Station({
    required this.name,
    required this.latitude,
    required this.longitude,
  });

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