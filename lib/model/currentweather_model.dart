class CurrentWeatherModel {
  final String location;
  final double temperature;
  final double feelsLike;
  final int humidity;
  final int windKph;
  final String condition;
  final String icon;
  final double precipMm;

  CurrentWeatherModel({
    required this.location,
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.windKph,
    required this.condition,
    required this.icon,
    required this.precipMm,
  });

  factory CurrentWeatherModel.fromJson(Map<String, dynamic> json) {
    return CurrentWeatherModel(
      location:
          '${json['location']['name']}, ${json['location']['region']}',
      temperature: json['current']['temp_c']?.toDouble() ?? 0.0,
      feelsLike: json['current']['feelslike_c']?.toDouble() ?? 0.0,
      humidity: json['current']['humidity']?.toInt() ?? 0,
      windKph: json['current']['wind_kph']?.toInt() ?? 0,
      condition: json['current']['condition']['text'] ?? 'Unknown',
      icon: 'https:${json['current']['condition']['icon']}',
      precipMm: json['current']['precip_mm']?.toDouble() ?? 0.0,
    );
  }
}
