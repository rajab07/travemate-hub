import 'package:geolocator/geolocator.dart';

Future<Position> determinePosition() async {
  bool serviceEnabled;
  LocationPermission permission;

  print("========== LOCATION DEBUG ==========");

  // Check if location services are enabled
  serviceEnabled = await Geolocator.isLocationServiceEnabled();
  print("Location Service Enabled: $serviceEnabled");

  if (!serviceEnabled) {
    throw Exception(
      'Location services are disabled. Please enable them.',
    );
  }

  // Check permission
  permission = await Geolocator.checkPermission();
  print("Current Permission: $permission");

  if (permission == LocationPermission.denied) {
    print("Requesting location permission...");

    permission = await Geolocator.requestPermission();
    print("Permission After Request: $permission");

    if (permission == LocationPermission.denied) {
      throw Exception('Location permission denied.');
    }
  }

  if (permission == LocationPermission.deniedForever) {
    throw Exception(
      'Location permission permanently denied. Please enable it from Settings.',
    );
  }

  // Get the latest GPS location
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.best,
      timeLimit: Duration(seconds: 15),
    ),
  );

  print("Latitude  : ${position.latitude}");
  print("Longitude : ${position.longitude}");
  print("Accuracy  : ${position.accuracy} meters");
  print("Altitude  : ${position.altitude}");
  print("Speed     : ${position.speed}");
  print("Heading   : ${position.heading}");
  print("Timestamp : ${position.timestamp}");
  print("====================================");

  return position;
}