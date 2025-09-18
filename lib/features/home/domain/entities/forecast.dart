class Forecast {
  final List<ForecastPeriod> periods;

  const Forecast({required this.periods});

  ForecastPeriod? periodForDate(DateTime date) {
    for (final period in periods) {
      if (period.date.year == date.year &&
          period.date.month == date.month &&
          period.date.day == date.day) {
        return period;
      }
    }
    return null;
  }
}

class ForecastPeriod {
  final DateTime date;
  final double maxTemperature;
  final double minTemperature;
  final double precipitationTotal;
  final int precipitationProbabilityMax;
  final double averageHumidity;
  final double averageCloudCover;
  final double averageWindSpeed;
  final double maxWindSpeed;
  final double maxWindGust;
  final int? weatherCode;

  const ForecastPeriod({
    required this.date,
    required this.maxTemperature,
    required this.minTemperature,
    required this.precipitationTotal,
    required this.precipitationProbabilityMax,
    required this.averageHumidity,
    required this.averageCloudCover,
    required this.averageWindSpeed,
    required this.maxWindSpeed,
    required this.maxWindGust,
    this.weatherCode,
  });
}