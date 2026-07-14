import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:turist_app/active_trip.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:turist_app/autj_view/chat_bort.dart';
import 'package:turist_app/autj_view/trip_details.dart';
import 'package:turist_app/autj_view/active_bottom_sheet.dart';
import 'package:turist_app/autj_view/bottom_sheet.dart';
import 'package:turist_app/autj_view/guider_dashboard.dart';
import 'package:turist_app/autj_view/notification_page.dart';
import 'package:turist_app/autj_view/request_to_join.dart';
import 'package:turist_app/autj_view/turist_profile.dart';
import 'package:turist_app/classes/action_button.dart';
import 'package:turist_app/components/custom_text.dart';
import 'package:turist_app/components/custom_text_button.dart';
import 'package:turist_app/components/inter_text.dart';
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/quick_action.dart/expences.dart';
import 'package:turist_app/quick_action.dart/weather.dart';
import 'package:turist_app/model/currentweather_model.dart';
import 'package:turist_app/services/weather_api.dart';
import 'package:turist_app/repository/creat_trip_repo.dart';
import 'package:turist_app/utils/app_colors.dart';

class TravellerDashbord extends StatefulWidget {
  const TravellerDashbord({super.key});

  @override
  State<TravellerDashbord> createState() => TravellerDashbordState();
}

class TravellerDashbordState extends State<TravellerDashbord> {
  late final Future<String> _userNameFuture;
  late final Future<CurrentWeatherModel> _weatherFuture;

  @override
  void initState() {
    super.initState();
    _userNameFuture = _loadUserName();
    _weatherFuture = WeatherApi.getCurrentWeather();
  }

  Future<String> _loadUserName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'Traveler';

    final snapshot = await FirebaseFirestore.instance.collection('signupuser').doc(user.uid).get();
    final data = snapshot.data();
    final name = data?['name']?.toString().trim();

    if (name != null && name.isNotEmpty) return name;
    if (user.displayName != null && user.displayName!.trim().isNotEmpty) return user.displayName!.trim();
    final email = user.email;
    if (email != null && email.contains('@')) return email.split('@').first;
    return 'Traveler';
  }

  // ✅ Function to fetch trips from created_trip_by_guide collection
  Future<List<QueryDocumentSnapshot>> _getGuideTrips() async {
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('created_trip_by_guide')
          .get();
      
      print('✅ Found ${querySnapshot.docs.length} trips in created_trip_by_guide');
      return querySnapshot.docs;
    } catch (e) {
      print('❌ Error fetching guide trips: $e');
      return [];
    }
  }

  // ✅ Function to build trip image from base64
  Widget _buildTripImage(String? base64Image, double height, double width) {
    if (base64Image == null || base64Image.isEmpty) {
      // Return default image if no base64
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          image: const DecorationImage(
            image: AssetImage('assets/tokyo.png'),
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    try {
      // Remove data URL prefix if present
      String imageData = base64Image;
      if (imageData.contains(',')) {
        imageData = imageData.split(',').last;
      }
      
      final bytes = base64Decode(imageData);
      
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          image: DecorationImage(
            image: MemoryImage(bytes),
            fit: BoxFit.cover,
          ),
        ),
      );
    } catch (e) {
      print('❌ Error decoding base64 image: $e');
      // Return default image on error
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          image: const DecorationImage(
            image: AssetImage('assets/tokyo.png'),
            fit: BoxFit.cover,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                child: Card(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => TuristProfile(),
                                  ),
                                );
                              },
                              child: ClipOval(
                                child: Image.asset('assets/sarah.png'),
                              ),
                            ),
                            FutureBuilder<String>(
                              future: _userNameFuture,
                              builder: (context, snapshot) {
                                final name = snapshot.data ?? 'Traveler';
                                return Flexible(
                                  child: customtext(
                                    text: 'Hello! $name',
                                    fontSize: 16,
                                    color: AppColors.black,
                                    fw: FontWeight.w600,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              },
                            ),
                            InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => NotificationPage(),
                                  ),
                                );
                              },
                              child: Image.asset('assets/bell.png'),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Image.asset('assets/sun.png'),
                            Column(
                              children: [
                                popintext(
                                  text: 'Current Weather',
                                  fontSize: 14,
                                  color: AppColors.grey,
                                  fw: FontWeight.w400,
                                ),
                                FutureBuilder<CurrentWeatherModel>(
                                  future: _weatherFuture,
                                  builder: (context, snapshot) {
                                    if (snapshot.connectionState == ConnectionState.waiting) {
                                      return popintext(
                                        text: 'Loading weather...',
                                        fontSize: 16,
                                        color: AppColors.black,
                                        fw: FontWeight.w600,
                                      );
                                    }
                                    if (!snapshot.hasData) {
                                      return popintext(
                                        text: 'Weather unavailable',
                                        fontSize: 16,
                                        color: AppColors.black,
                                        fw: FontWeight.w600,
                                      );
                                    }
                                    final weather = snapshot.data!;
                                    return popintext(
                                      text: '${weather.condition} • ${weather.temperature.toStringAsFixed(0)}℃',
                                      fontSize: 16,
                                      color: AppColors.black,
                                      fw: FontWeight.w600,
                                    );
                                  },
                                ),
                              ],
                            ),
                            SizedBox(width: screenWidth * 0.04),
                            InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const WeatherPage(),
                                  ),
                                );
                              },
                              child: inter(
                                text: 'View Forecast',
                                fontSize: 12,
                                color: AppColors.blueascent,
                                fw: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(height: screenHeight * 0.03),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 10),

              // ✅ Scheduled Trips - Now loading from created_trip_by_guide
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    customtext(
                      text: 'Scheduled Trips',
                      fontSize: 24,
                      color: AppColors.black,
                      fw: FontWeight.w600,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => GuiderDashboard(),
                          ),
                        );
                      },
                      child: IconButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => TuristProfile(),
                            ),
                          );
                        },
                        icon: Icon(Icons.arrow_forward, color: AppColors.black),
                      ),
                    ),
                  ],
                ),
              ),

              // ✅ FutureBuilder for Scheduled Trips from created_trip_by_guide
              FutureBuilder<List<QueryDocumentSnapshot>>(
                future: _getGuideTrips(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: Text(
                          'Error loading trips: ${snapshot.error}',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text('No scheduled trips found'),
                      ),
                    );
                  }

                  final trips = snapshot.data!;
                  
                  // ✅ Display trips in horizontal scroll
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: trips.map((doc) {
                          final tripData = doc.data() as Map<String, dynamic>;
                          
                          // Extract trip details with null safety
                          final String location = tripData['location']?.toString() ?? 'Unknown Location';
                          final String username = tripData['username']?.toString() ?? 'Unknown Guide';
                          final int members = tripData['members'] is int 
                              ? tripData['members'] 
                              : int.tryParse(tripData['members']?.toString() ?? '0') ?? 0;
                          
                          // ✅ Get base64 image from Firestore
                          final String? tripImageBase64 = tripData['tripImageBase64']?.toString();
                          
                          // Handle dates
                          String dateRange = 'Date not set';
                          if (tripData['startDate'] != null && tripData['endDate'] != null) {
                            try {
                              final startDate = (tripData['startDate'] as Timestamp).toDate();
                              final endDate = (tripData['endDate'] as Timestamp).toDate();
                              dateRange = '${startDate.day}–${endDate.day} ${_getMonthAbbr(endDate.month)}, ${endDate.year}';
                            } catch (e) {
                              dateRange = 'Date not set';
                            }
                          }
                          
                          // Get weather (you can fetch from API or use placeholder)
                          String weatherTemp = '26℃';
                          // You can add weather fetching logic here if needed
                          
                          return Padding(
                            padding: const EdgeInsets.only(right: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                InkWell(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => TripDaetails(),
                                      ),
                                    );
                                  },
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: _buildTripImage(
                                      tripImageBase64,
                                      screenHeight * 0.2,
                                      screenWidth * 0.6,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                // Trip Location
                                popintext(
                                  text: location,
                                  fontSize: 16,
                                  color: AppColors.black,
                                  fw: FontWeight.w600,
                                ),
                                const SizedBox(height: 4),
                                // Date and Weather
                                Row(
                                  children: [
                                    popintext(
                                      text: dateRange,
                                      fontSize: 14,
                                      color: AppColors.grey,
                                    ),
                                    const SizedBox(width: 12),
                                    popintext(
                                      text: weatherTemp,
                                      fontSize: 14,
                                      color: AppColors.grey,
                                    ),
                                    const SizedBox(width: 4),
                                    Image.asset(
                                      'assets/cloud.png',
                                      height: 20,
                                      width: 20,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                // Planned by and members
                                Row(
                                  children: [
                                    popintext(
                                      text: 'Planned by ',
                                      fontSize: 14,
                                      color: AppColors.grey,
                                      fw: FontWeight.w400,
                                    ),
                                    customtext(
                                      text: username,
                                      fontSize: 14,
                                      color: AppColors.grey,
                                      fw: FontWeight.w600,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(width: 8),
                                    popintext(
                                      text: members.toString(),
                                      fontSize: 14,
                                      color: AppColors.grey,
                                      fw: FontWeight.w400,
                                    ),
                                    const SizedBox(width: 4),
                                    Image.asset(
                                      'assets/personicon.png',
                                      color: AppColors.grey,
                                      height: 16,
                                      width: 16,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),

              //quick action start
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: popintext(
                    text: 'Quick Actions',
                    fontSize: 24,
                    color: AppColors.black,
                    fw: FontWeight.w600,
                  ),
                ),
              ),

              SizedBox(height: screenHeight * 0.01),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RequesttojoinTripDetails(),
                        ),
                      );
                    },
                    child: actionButton(Icons.group_outlined, 'Join Trip'),
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => expencesPage()),
                      );
                    },
                    child: actionButton(Icons.credit_card, 'Expenses'),
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ActiveBottomSheet(),
                        ),
                      );
                    },
                    child: actionButton(Icons.calendar_today, 'Bookings'),
                  ),
                  Center(
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => WeatherPage(),
                          ),
                        );
                      },
                      child: actionButton(Icons.cloud_outlined, 'Weather'),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => guideBottomSheet(),
                        ),
                      );
                    },
                    child: actionButton(Icons.menu_book, 'Guides'),
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => ChatBort()),
                      );
                    },
                    child: actionButton(Icons.smart_toy_outlined, 'Chat Bot'),
                  ),
                ],
              ),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    popintext(
                      text: 'Active Trips',
                      fontSize: 24,
                      color: AppColors.black,
                      fw: FontWeight.w600,
                    ),
                    InkWell(
                      onTap: () {
                        setState(() {});
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => ActiveTrip()),
                        );
                      },
                      child: Image.asset('assets/icon.png'),
                    ),
                  ],
                ),
              ),

              // grid view builder start
              FutureBuilder(
                future: CreatTripRepo().activeTripsGet(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text('No active trips found'));
                  }

                  final trips = snapshot.data!;

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemCount: trips.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.7,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                    itemBuilder: (context, index) {
                      final trip = trips[index];

                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius:
                                          BorderRadiusGeometry.circular(15),
                                      child: Image.asset(
                                        'assets/swizerland3.png',
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        height: 120,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                            child: ClipOval(
                                              child: Image.asset(
                                                'assets/maria.png',
                                              ),
                                            ),
                                          ),
                                          Column(
                                            children: [
                                              inter(
                                                text: 'Planned by ',
                                                fontSize: 12,
                                                color: AppColors.white,
                                                fw: FontWeight.w400,
                                              ),
                                              inter(
                                                text: trip.username.toString(),
                                                fontSize: 12,
                                                color: AppColors.white,
                                                fw: FontWeight.w400,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 15,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      popintext(
                                        text: trip.location.toString(),
                                        fontSize: 16,
                                        color: AppColors.black,
                                        fw: FontWeight.w600,
                                      ),
                                    ],
                                  ),
                                  inter(
                                    text:
                                        '${trip.startDate.day} to ${trip.endDate.day}-${trip.endDate.month}-${trip.endDate.year}',
                                    fontSize: 12,
                                    color: AppColors.grey,
                                    fw: FontWeight.w400,
                                  ),
                                  SizedBox(height: screenHeight * 0.02),
                                  Center(
                                    child: CustomButton(
                                      title: 'Join',
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                RequesttojoinTripDetails(),
                                          ),
                                        );
                                      },
                                      bgColor: AppColors.blueascent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
              Container(height: screenHeight * 0.04),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ Helper function to get month abbreviation
  String _getMonthAbbr(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }
}