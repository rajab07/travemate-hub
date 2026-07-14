import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:turist_app/autj_view/creat_trip.dart';
import 'package:turist_app/autj_view/notification_page.dart';
import 'package:turist_app/classes/day_classes.dart' show DayClasses;
import 'package:turist_app/classes/degree_class.dart';
import 'package:turist_app/components/inter_text.dart';
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/practise/watsapp_service.dart';
import 'package:turist_app/repository/creat_trip_repo.dart';
import 'package:turist_app/utils/app_colors.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class TripDaetails extends StatefulWidget {
  const TripDaetails({super.key});

  @override
  State<TripDaetails> createState() => _TripDaetailsState();
}

final dayClass = DayClasses();
final degreeClass = DegreeClass();

class _TripDaetailsState extends State<TripDaetails> {
  get selectedDayIndex => null;
  
  // Weather cache to avoid multiple API calls
  Map<String, Map<String, dynamic>> weatherCache = {};

  // ✅ Function to open Google Maps with location name
  Future<void> _openGoogleMaps(String locationName) async {
    print('🔍 Opening Google Maps with location: $locationName');
    
    // Check if location is empty or null
    if (locationName == null || locationName.isEmpty || locationName == 'null') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No location available'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      // Encode the location name for URL
      final encodedLocation = Uri.encodeComponent(locationName);
      
      // Create Google Maps URL with the location name
      final Uri uri = Uri.parse(
        "https://www.google.com/maps/search/?api=1&query=$encodedLocation"
      );
      
      print('🌐 Opening URL: $uri');
      
      // Check if can launch
      final canLaunch = await canLaunchUrl(uri);
      print('✅ Can launch: $canLaunch');
      
      if (canLaunch) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        print('✅ Google Maps opened successfully');
      } else {
        throw 'Could not launch Google Maps';
      }
    } catch (e) {
      print('❌ Error opening Google Maps: $e');
      
      // Try fallback URL
      try {
        final fallbackUri = Uri.parse(
          "https://www.google.com/maps?q=${Uri.encodeComponent(locationName)}"
        );
        if (await canLaunchUrl(fallbackUri)) {
          await launchUrl(fallbackUri, mode: LaunchMode.externalApplication);
          return;
        }
      } catch (e) {
        print('❌ Fallback also failed: $e');
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open Google Maps. Please try again.'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  // ✅ Function to fetch weather for the trip location from Firestore
  Future<Map<String, dynamic>> fetchWeatherForLocation(String location) async {
    // Check cache first
    if (weatherCache.containsKey(location)) {
      print("✅ Using cached weather for: $location");
      return weatherCache[location]!;
    }

    // If location is empty, return error
    if (location.isEmpty || location == 'null') {
      print("⚠️ No location provided");
      return {
        'temperature': 'N/A',
        'condition': 'No location found',
        'location': 'Unknown',
        'error': true,
      };
    }

    try {
      print("🌤️ Fetching weather for trip location: '$location'");
      
      // Direct API call with the location from Firestore
      final uri = Uri.https(
        "api.weatherapi.com",
        "/v1/current.json",
        {
          "key": "719ecfbb4d5b43199e563617240210",
          "q": location,
          "aqi": "yes",
        },
      );

      print("📡 Request URL: $uri");

      final response = await http.get(uri);

      print("📡 Status Code: ${response.statusCode}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        final weatherInfo = {
          'temperature': data['current']['temp_c'].toString(),
          'condition': data['current']['condition']['text'],
          'location': data['location']['name'] ?? location,
          'region': data['location']['region'] ?? '',
          'country': data['location']['country'] ?? '',
          'feelsLike': data['current']['feelslike_c'].toString(),
          'humidity': data['current']['humidity'].toString(),
          'windSpeed': data['current']['wind_kph'].toString(),
          'icon': data['current']['condition']['icon'] ?? '',
          'error': false,
        };
        
        print("✅ Weather: ${weatherInfo['location']} - ${weatherInfo['temperature']}°C - ${weatherInfo['condition']}");
        
        // Cache the result
        weatherCache[location] = weatherInfo;
        return weatherInfo;
      } else {
        print("❌ API Error: ${response.statusCode}");
        print("❌ Response: ${response.body}");
        return {
          'temperature': 'N/A',
          'condition': 'Weather unavailable',
          'location': location,
          'error': true,
        };
      }
    } catch (e) {
      print('❌ Error fetching weather for $location: $e');
      return {
        'temperature': 'N/A',
        'condition': 'Weather unavailable',
        'location': location,
        'error': true,
      };
    }
  }

  // ✅ Function to decode base64 image from Firestore
  Widget buildTripImage(String? base64Image) {
    print("🔍 buildTripImage called with: ${base64Image != null ? 'Image data present (length: ${base64Image.length})' : 'null'}");
    
    if (base64Image == null || base64Image.isEmpty) {
      print("⚠️ No trip image found, using default");
      return _buildDummyImage();
    }

    try {
      // Remove data URL prefix if present
      String imageData = base64Image;
      if (imageData.contains(',')) {
        imageData = imageData.split(',').last;
      }
      
      print("🖼️ Loading trip image from base64");
      final bytes = base64Decode(imageData);
      print("✅ Image decoded successfully, size: ${bytes.length} bytes");
      
      return Image.memory(
        bytes,
        width: double.infinity,
        height: 200,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          print("❌ Error displaying image: $error");
          return _buildDummyImage();
        },
      );
    } catch (e) {
      print("❌ Error decoding base64: $e");
      return _buildDummyImage();
    }
  }

  // ✅ Dummy/Placeholder image
  Widget _buildDummyImage() {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.blueascent.withOpacity(0.3),
            AppColors.blueascent.withOpacity(0.1),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.trip_origin,
              size: 50,
              color: AppColors.blueascent.withOpacity(0.5),
            ),
            const SizedBox(height: 8),
            inter(
              text: 'No Image',
              fontSize: 14,
              color: AppColors.grey.withOpacity(0.7),
              fw: FontWeight.w400,
            ),
          ],
        ),
      ),
    );
  }

  // ✅ Get weather icon based on condition
  IconData getWeatherIcon(String condition) {
    final lowerCondition = condition.toLowerCase();
    
    if (lowerCondition.contains('sunny') || lowerCondition.contains('clear')) {
      return Icons.wb_sunny;
    } else if (lowerCondition.contains('cloudy') || lowerCondition.contains('overcast')) {
      return Icons.wb_cloudy;
    } else if (lowerCondition.contains('rain') || lowerCondition.contains('drizzle') || 
               lowerCondition.contains('shower')) {
      return Icons.grain;
    } else if (lowerCondition.contains('thunder') || lowerCondition.contains('storm')) {
      return Icons.flash_on;
    } else if (lowerCondition.contains('snow') || lowerCondition.contains('blizzard')) {
      return Icons.ac_unit;
    } else if (lowerCondition.contains('mist') || lowerCondition.contains('fog') || 
               lowerCondition.contains('haze')) {
      return Icons.foggy;
    } else if (lowerCondition.contains('wind')) {
      return Icons.air;
    } else {
      return Icons.wb_cloudy;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenheight = MediaQuery.of(context).size.height;
    
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(Icons.arrow_back, color: AppColors.black),
        ),
        title: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: popintext(
            text: 'Trip Details',
            fontSize: 20,
            color: AppColors.black,
            fw: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: Icon(Icons.more_vert, color: AppColors.black),
          ),
        ],
      ),
      body: FutureBuilder(
        future: CreatTripRepo().activeTripsGet(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 60, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${snapshot.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {});
                    },
                    child: Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.trip_origin, size: 60, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No active trips found'),
                ],
              ),
            );
          }

          final trips = snapshot.data!;
          print("📊 Total trips loaded: ${trips.length}");

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            itemCount: trips.length,
            itemBuilder: (context, index) {
              final trip = trips[index];
              
              // Get location as string from Firestore
              String tripLocation = trip.location?.toString() ?? '';
              print('📍 Trip ${index + 1} Location: "$tripLocation"');
              
              // Fetch weather for the trip location
              return FutureBuilder(
                future: fetchWeatherForLocation(tripLocation),
                builder: (context, weatherSnapshot) {
                  if (weatherSnapshot.connectionState == ConnectionState.waiting) {
                    return Column(
                      children: [
                        _buildTripCard(trip, screenWidth, screenheight, null, true),
                        const SizedBox(height: 20),
                        const Center(child: CircularProgressIndicator()),
                      ],
                    );
                  }

                  final weatherData = weatherSnapshot.data ?? {
                    'temperature': 'N/A',
                    'condition': 'Unavailable',
                    'location': tripLocation,
                    'error': true,
                  };

                  return Column(
                    children: [
                      _buildTripCard(trip, screenWidth, screenheight, weatherData, false),
                      // ✅ Removed Pending Requests and Members sections
                      _buildExpensesSection(trip, screenheight),
                      _buildWeatherDetailSection(weatherData, screenWidth, screenheight),
                      _buildDaysSection(screenheight),
                      _buildGroupChatSection(screenheight),
                      const SizedBox(height: 20),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  // ✅ Build trip card with clickable location
  Widget _buildTripCard(trip, double screenWidth, double screenheight, Map<String, dynamic>? weatherData, bool isLoading) {
    bool hasError = weatherData != null && weatherData['error'] == true;
    
    // Get location as string from Firestore
    final String locationName = trip.location?.toString() ?? 'Unknown Location';
    final bool noLocation = locationName.isEmpty || locationName == 'null' || locationName == 'Unknown Location';
    
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Trip Image
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(15),
              topRight: Radius.circular(15),
            ),
            child: buildTripImage(trip.tripImageBase64),
          ),
          
          // Trip details
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Planned by
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundImage: AssetImage('assets/maria.png'),
                    ),
                    const SizedBox(width: 8),
                    inter(
                      text: 'Planned by ',
                      fontSize: 12,
                      color: AppColors.black,
                      fw: FontWeight.w400,
                    ),
                    inter(
                      text: trip.username?.toString() ?? 'Unknown',
                      fontSize: 12,
                      color: AppColors.blueascent,
                      fw: FontWeight.w600,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                
                // Clickable Location with Weather
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          if (noLocation) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('No location available for this trip'),
                                backgroundColor: Colors.orange,
                              ),
                            );
                          } else {
                            _openGoogleMaps(locationName);
                          }
                        },
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 18,
                              color: noLocation ? Colors.grey : AppColors.blueascent,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: popintext(
                                text: noLocation ? 'No Location' : locationName,
                                fontSize: 16,
                                color: noLocation ? Colors.grey : AppColors.blueascent,
                                fw: FontWeight.w600,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Show weather if available and not loading
                    if (!isLoading && weatherData != null && !hasError && weatherData['temperature'] != 'N/A') ...[
                      inter(
                        text: '${weatherData['temperature']}°C',
                        fontSize: 14,
                        color: AppColors.grey,
                        fw: FontWeight.w400,
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        getWeatherIcon(weatherData['condition']),
                        color: AppColors.grey,
                        size: 20,
                      ),
                    ],
                    // Show error message if weather failed
                    if (!isLoading && hasError) ...[
                      inter(
                        text: noLocation ? '📍 No location' : '⚠️ Weather unavailable',
                        fontSize: 12,
                        color: Colors.red,
                        fw: FontWeight.w400,
                      ),
                    ],
                    // Show loading indicator
                    if (isLoading) ...[
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                
                // Dates
                Row(
                  children: [
                    Icon(Icons.calendar_month_outlined, size: 18, color: AppColors.grey),
                    const SizedBox(width: 4),
                    inter(
                      text: '${trip.startDate?.day ?? ''} to ${trip.endDate?.day ?? ''}-${trip.endDate?.month ?? ''}-${trip.endDate?.year ?? ''}',
                      fontSize: 14,
                      color: AppColors.grey,
                      fw: FontWeight.w400,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                
                // Members
                Row(
                  children: [
                    Icon(Icons.person_3_outlined, size: 18, color: AppColors.grey),
                    const SizedBox(width: 4),
                    popintext(
                      text: trip.members?.toString() ?? '0',
                      fontSize: 14,
                      color: AppColors.grey,
                      fw: FontWeight.w400,
                    ),
                    inter(
                      text: ' Members',
                      fontSize: 14,
                      color: AppColors.grey,
                      fw: FontWeight.w400,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ✅ Expenses section
  Widget _buildExpensesSection(trip, double screenheight) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: popintext(
            text: 'Expenses',
            fontSize: 16,
            color: AppColors.black,
            fw: FontWeight.w600,
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => CreatTrip()),
                  );
                },
                icon: Icon(Icons.add, color: AppColors.blueascent, size: 22),
              ),
              inter(
                text: 'Add',
                fontSize: 14,
                color: AppColors.blueascent,
                fw: FontWeight.w400,
              ),
            ],
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: inter(
            text: 'Total Expenses',
            fontSize: 14,
            color: AppColors.grey,
            fw: FontWeight.w400,
          ),
          trailing: popintext(
            text: '${trip.totalSpendExpense ?? 0}',
            fontSize: 18,
            color: AppColors.blueascent,
            fw: FontWeight.w600,
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: inter(
            text: 'Per Person',
            fontSize: 14,
            color: AppColors.grey,
            fw: FontWeight.w400,
          ),
          trailing: inter(
            text: '${trip.perPersonExpense ?? 0}',
            fontSize: 14,
            color: AppColors.grey,
            fw: FontWeight.w600,
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.business, size: 20, color: AppColors.grey),
          title: inter(
            text: 'Hotel Booking',
            fontSize: 14,
            color: AppColors.black,
            fw: FontWeight.w400,
          ),
          trailing: popintext(
            text: '${trip.hotelExpense ?? 0}',
            fontSize: 14,
            color: AppColors.black,
            fw: FontWeight.w600,
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.location_on_outlined, size: 20, color: AppColors.grey),
          title: inter(
            text: 'Transportation',
            fontSize: 14,
            color: AppColors.black,
            fw: FontWeight.w400,
          ),
          trailing: popintext(
            text: '${trip.transportationExpense ?? 0}',
            fontSize: 14,
            color: AppColors.black,
            fw: FontWeight.w600,
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.room_service_outlined, size: 20, color: AppColors.grey),
          title: inter(
            text: 'Dinner Restaurant',
            fontSize: 14,
            color: AppColors.black,
            fw: FontWeight.w400,
          ),
          trailing: popintext(
            text: '${trip.dinnerExpense ?? 0}',
            fontSize: 14,
            color: AppColors.black,
            fw: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // ✅ Weather detail section
  Widget _buildWeatherDetailSection(Map<String, dynamic> weatherData, double screenWidth, double screenheight) {
    bool hasError = weatherData['error'] == true;
    bool noLocation = weatherData['location'] == 'Unknown' || weatherData['location'].isEmpty;
    
    if (hasError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          popintext(
            text: 'Weather',
            fontSize: 16,
            color: AppColors.black,
            fw: FontWeight.w600,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(15),
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  noLocation ? Icons.location_off : Icons.wb_cloudy,
                  color: Colors.orange,
                  size: 35,
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      popintext(
                        text: noLocation ? 'No Location Found' : 'Weather Unavailable',
                        fontSize: 18,
                        color: Colors.orange,
                        fw: FontWeight.w600,
                      ),
                      inter(
                        text: noLocation 
                          ? 'Please add a location for this trip' 
                          : 'Could not fetch weather data for this location',
                        fontSize: 14,
                        color: AppColors.grey,
                        fw: FontWeight.w400,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      );
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        popintext(
          text: 'Weather at ${weatherData['location']}',
          fontSize: 16,
          color: AppColors.black,
          fw: FontWeight.w600,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(15),
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Container(
                height: 60,
                width: 60,
                decoration: BoxDecoration(
                  color: Color.fromARGB(83, 191, 216, 249),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  getWeatherIcon(weatherData['condition']),
                  color: AppColors.blueascent,
                  size: 35,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    popintext(
                      text: '${weatherData['temperature']}°C',
                      fontSize: 28,
                      color: AppColors.black,
                      fw: FontWeight.w600,
                    ),
                    inter(
                      text: weatherData['condition'],
                      fontSize: 14,
                      color: AppColors.grey,
                      fw: FontWeight.w400,
                    ),
                    if (weatherData['feelsLike'] != 'N/A') ...[
                      const SizedBox(height: 4),
                      inter(
                        text: 'Feels like ${weatherData['feelsLike']}°C • Humidity ${weatherData['humidity']}%',
                        fontSize: 12,
                        color: AppColors.grey,
                        fw: FontWeight.w400,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // ✅ Days section
  Widget _buildDaysSection(double screenheight) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        popintext(
          text: 'Trip Schedule',
          fontSize: 16,
          color: AppColors.black,
          fw: FontWeight.w600,
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 40,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: dayClass.days.length,
            itemBuilder: (context, index) {
              final isSelected = selectedDayIndex == index;
              return GestureDetector(
                onTap: () {
                  setState(() {});
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.blueascent : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: Text(
                        dayClass.days[index],
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected ? AppColors.white : AppColors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // ✅ Group chat section
  Widget _buildGroupChatSection(double screenheight) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        popintext(
          text: 'Group Chat',
          fontSize: 16,
          color: AppColors.black,
          fw: FontWeight.w600,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: () async {
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (_) => const Center(
                child: CircularProgressIndicator(),
              ),
            );

            await WhatsAppService.openChat(
              context: context,
              phone: '923288898341',
              message: 'Hello! I want to join the trip 😊',
            );

            // ignore: use_build_context_synchronously
            Navigator.pop(context);
          },
          leading: Container(
            height: 55,
            width: 55,
            decoration: BoxDecoration(
              color: AppColors.green,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.messenger_outline_rounded,
              color: AppColors.white,
              size: 28,
            ),
          ),
          title: inter(
            text: 'Open Chat',
            fontSize: 16,
            color: AppColors.black,
            fw: FontWeight.w600,
          ),
          subtitle: inter(
            text: 'Chat with guider or honour from here',
            fontSize: 11,
            color: AppColors.grey,
            fw: FontWeight.w300,
          ),
        ),
      ],
    );
  }
}