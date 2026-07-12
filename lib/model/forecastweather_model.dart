class ForecastWeatherModel {
  final String location;
  final List<DayForecast> forecast;

  ForecastWeatherModel({
    required this.location,
    required this.forecast,
  });

  factory ForecastWeatherModel.fromJson(Map<String, dynamic> json) {
    final forecastDays = json['forecast']['forecastday'] as List<dynamic>? ?? [];
    final forecast = forecastDays
        .map((day) => DayForecast.fromJson(day as Map<String, dynamic>))
        .toList();

    return ForecastWeatherModel(
      location:
          '${json['location']['name']}, ${json['location']['region']}',
      forecast: forecast,
    );
  }
}

class DayForecast {
  final String date;
  final double maxTempC;
  final double minTempC;
  final double avgTempC;
  final String condition;
  final String icon;
  final double chanceOfRain;
  final double precipMm;
  final int humidity;
  final int windKph;

  DayForecast({
    required this.date,
    required this.maxTempC,
    required this.minTempC,
    required this.avgTempC,
    required this.condition,
    required this.icon,
    required this.chanceOfRain,
    required this.precipMm,
    required this.humidity,
    required this.windKph,
  });

  factory DayForecast.fromJson(Map<String, dynamic> json) {
    final day = json['day'] as Map<String, dynamic>;
    return DayForecast(
      date: json['date'] ?? '',
      maxTempC: day['maxtemp_c']?.toDouble() ?? 0.0,
      minTempC: day['mintemp_c']?.toDouble() ?? 0.0,
      avgTempC: day['avgtemp_c']?.toDouble() ?? 0.0,
      condition: day['condition']['text'] ?? 'Unknown',
      icon: 'https:${day['condition']['icon']}',
      chanceOfRain: day['daily_chance_of_rain']?.toDouble() ?? 0.0,
      precipMm: day['totalprecip_mm']?.toDouble() ?? 0.0,
      humidity: day['avghumidity']?.toInt() ?? 0,
      windKph: day['maxwind_kph']?.toInt() ?? 0,
    );
  }
}
