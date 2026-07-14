import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:turist_app/model/currentweather_model.dart';
import 'package:turist_app/model/forecastweather_model.dart';
import 'package:turist_app/services/geo_locator.dart';

class WeatherApi {
  static const String apiKey = "719ecfbb4d5b43199e563617240210";
  static const String host = "api.weatherapi.com";

  static double lat = 0.0;
  static double lon = 0.0;

  // Updated method to accept location parameter
  static Future<CurrentWeatherModel> getCurrentWeather({String? location}) async {
    String queryLocation;
    
    if (location != null && location.isNotEmpty) {
      // Use the provided location (from trip)
      queryLocation = location;
      print("\n========== CURRENT WEATHER FOR TRIP LOCATION ==========");
      print("Trip Location: $location");
    } else {
      // Fallback to device location if no location provided
      final deviceLocation = await determinePosition();
      lat = deviceLocation.latitude;
      lon = deviceLocation.longitude;
      queryLocation = "$lat,$lon";
      print("\n========== CURRENT WEATHER (DEVICE LOCATION) ==========");
      print("Device Latitude : $lat");
      print("Device Longitude: $lon");
    }

    final uri = Uri.https(
      host,
      "/v1/current.json",
      {
        "key": apiKey,
        "q": queryLocation,
        "aqi": "yes",
      },
    );

    print("Request URL:");
    print(uri);

    final response = await http.get(uri);

    print("Status Code: ${response.statusCode}");
    print("Raw Response:");
    print(response.body);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      print("\n===== WEATHER API LOCATION =====");
      print("Name       : ${data["location"]["name"]}");
      print("Region     : ${data["location"]["region"]}");
      print("Country    : ${data["location"]["country"]}");
      print("Latitude   : ${data["location"]["lat"]}");
      print("Longitude  : ${data["location"]["lon"]}");
      print("Local Time : ${data["location"]["localtime"]}");

      print("\n===== CURRENT WEATHER =====");
      print("Temperature: ${data["current"]["temp_c"]}°C");
      print("Condition  : ${data["current"]["condition"]["text"]}");
      print("Humidity   : ${data["current"]["humidity"]}%");
      print("Wind       : ${data["current"]["wind_kph"]} km/h");
      print("Feels Like : ${data["current"]["feelslike_c"]}°C");
      print("===============================\n");

      return CurrentWeatherModel.fromJson(data);
    } else {
      print("API ERROR:");
      print(response.body);

      throw Exception(
        "Failed to load current weather\n${response.body}",
      );
    }
  }

  // Updated forecast method to accept location parameter
  static Future<ForecastWeatherModel> getWeatherForecast({
    String? location,
    int days = 7,
  }) async {
    String queryLocation;
    
    if (location != null && location.isNotEmpty) {
      queryLocation = location;
      print("\n========== FORECAST FOR TRIP LOCATION ==========");
      print("Trip Location: $location");
    } else {
      final deviceLocation = await determinePosition();
      lat = deviceLocation.latitude;
      lon = deviceLocation.longitude;
      queryLocation = "$lat,$lon";
      print("\n========== FORECAST (DEVICE LOCATION) ==========");
      print("Device Latitude : $lat");
      print("Device Longitude: $lon");
    }

    final uri = Uri.https(
      host,
      "/v1/forecast.json",
      {
        "key": apiKey,
        "q": queryLocation,
        "days": "$days",
        "aqi": "yes",
        "alerts": "yes",
      },
    );

    print("Request URL:");
    print(uri);

    final response = await http.get(uri);

    print("Status Code: ${response.statusCode}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      print("Forecast Location: ${data["location"]["name"]}");
      print("Forecast Region  : ${data["location"]["region"]}");

      return ForecastWeatherModel.fromJson(data);
    } else {
      print("Forecast Error:");
      print(response.body);

      throw Exception(
        "Failed to load forecast\n${response.body}",
      );
    }
  }
}