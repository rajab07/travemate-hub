import 'package:flutter/material.dart';
import 'package:turist_app/autj_view/guider_profile.dart';
import 'package:turist_app/autj_view/notification_page.dart';
import 'package:turist_app/autj_view/request_to_join.dart';
import 'package:turist_app/autj_view/tourist_dashbord.dart';
import 'package:turist_app/components/custom_text_button.dart';
import 'package:turist_app/components/inter_text.dart';
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/repository/creat_trip_repo.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:turist_app/utils/app_colors.dart';
import 'package:turist_app/services/weather_api.dart';
import 'package:turist_app/model/currentweather_model.dart';

class GuiderDashboard extends StatefulWidget {
  const GuiderDashboard({super.key});

  @override
  State<GuiderDashboard> createState() => _GuiderDashboardState();
}

bool isFavorite = false;

class _GuiderDashboardState extends State<GuiderDashboard> {
  late final Future<String> _userNameFuture;

  @override
  void initState() {
    super.initState();
    _userNameFuture = _loadUserName();
    markAllAsRead();
  }
  
  // Mark read messages 
  Future<void> markAllAsRead() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final snapshot = await FirebaseFirestore.instance
        .collection('notifications')
        .where('receiverId', isEqualTo: uid)
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in snapshot.docs) {
      await doc.reference.update({
        'isRead': true,
      });
    }
  }

  Future<String> _loadUserName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'Guider';

    final snapshot = await FirebaseFirestore.instance.collection('signupuser').doc(user.uid).get();
    final data = snapshot.data();
    final name = data?['name']?.toString().trim();
    if (name != null && name.isNotEmpty) return name;
    if (user.displayName != null && user.displayName!.trim().isNotEmpty) return user.displayName!.trim();
    final email = user.email;
    if (email != null && email.contains('@')) return email.split('@').first;
    return 'Guider';
  }

  // ✅ Function to get weather icon based on condition
  Widget _getWeatherIcon(String condition) {
    final conditionLower = condition.toLowerCase();
    if (conditionLower.contains('sunny') || conditionLower.contains('clear')) {
      return const Icon(Icons.wb_sunny, color: Colors.amber, size: 20);
    } else if (conditionLower.contains('patchy rain') || conditionLower.contains('rain') || conditionLower.contains('drizzle') || conditionLower.contains('shower')) {
      return const Icon(Icons.umbrella, color: Colors.blue, size: 20);
    } else if (conditionLower.contains('cloud') || conditionLower.contains('overcast')) {
      return const Icon(Icons.cloud, color: Colors.grey, size: 20);
    } else if (conditionLower.contains('thunder') || conditionLower.contains('storm')) {
      return const Icon(Icons.flash_on, color: Colors.orange, size: 20);
    } else if (conditionLower.contains('snow') || conditionLower.contains('sleet')) {
      return const Icon(Icons.ac_unit, color: Colors.lightBlue, size: 20);
    } else if (conditionLower.contains('fog') || conditionLower.contains('mist')) {
      return const Icon(Icons.foggy, color: Colors.grey, size: 20);
    } else if (conditionLower.contains('wind') || conditionLower.contains('breeze')) {
      return const Icon(Icons.air, color: Colors.grey, size: 20);
    } else {
      return const Icon(Icons.wb_cloudy, color: Colors.grey, size: 20);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            child: ClipOval(
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => GuiderProfile()),
                  );
                },
                child: Image.asset('assets/guider.png', fit: BoxFit.cover),
              ),
            ),
          ),
        ),
        title: Center(
          child: FutureBuilder<String>(
            future: _userNameFuture,
            builder: (context, snapshot) {
              final name = snapshot.data ?? 'Guider';
              return popintext(
                text: 'Hello! $name',
                fontSize: 16,
                color: AppColors.black,
                fw: FontWeight.w600,
              );
            },
          ),
        ),
        actions: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('notifications')
                .where(
                  'receiverId',
                  isEqualTo: FirebaseAuth.instance.currentUser?.uid,
                )
                .where('isRead', isEqualTo: false)
                .snapshots(),
            builder: (context, snapshot) {
              int notificationCount = snapshot.data?.docs.length ?? 0;

              return InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => NotificationPage(),
                    ),
                  );
                },
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Image.asset(
                      'assets/bell.png',
                      width: 28,
                      height: 28,
                    ),
                    if (notificationCount > 0)
                      Positioned(
                        right: -6,
                        top: -6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              notificationCount > 99
                                  ? '99+'
                                  : notificationCount.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),

      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 20),
        child: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: screenHeight * 0.04),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  popintext(
                    text: 'Upcoming Trips',
                    fontSize: 24,
                    color: AppColors.black,
                    fw: FontWeight.w600,
                  ),
                  IconButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TouristDashbord(),
                        ),
                      );
                    },
                    icon: Icon(Icons.arrow_forward, color: AppColors.black),
                  ),
                ],
              ),
              
              // ✅ Main Trip Card with Weather
              FutureBuilder<CurrentWeatherModel>(
                future: WeatherApi.getCurrentWeather(),
                builder: (context, weatherSnapshot) {
                  String temp = '--°';
                  String condition = 'Loading...';
                  Widget weatherIcon = const Icon(Icons.wb_cloudy, color: Colors.white);
                  
                  if (weatherSnapshot.hasData) {
                    final weather = weatherSnapshot.data!;
                    temp = '${weather.temperature.toStringAsFixed(0)}°C';
                    condition = weather.condition;
                    weatherIcon = _getWeatherIcon(weather.condition);
                  }
                  
                  return Card(
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Image.asset(
                            'assets/swizerland.png',
                            width: screenWidth * 1,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.asset(
                                      'assets/maria.png',
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  SizedBox(width: screenWidth * 0.02),
                                  inter(
                                    text: 'Maria Joe',
                                    fontSize: 16,
                                    color: AppColors.white,
                                    fw: FontWeight.w400,
                                  ),
                                  SizedBox(width: screenWidth * 0.01),
                                  inter(
                                    text: '2d left',
                                    fontSize: 12,
                                    color: AppColors.white,
                                    fw: FontWeight.w400,
                                  ),
                                ],
                              ),
                              inter(
                                text: 'Swiss Alps, Switzerland',
                                fontSize: 16,
                                color: AppColors.white,
                                fw: FontWeight.w600,
                              ),
                              const SizedBox(height: 8),
                              // ✅ Show Weather with icon, temp, and condition
                              Row(
                                children: [
                                  weatherIcon,
                                  const SizedBox(width: 8),
                                  inter(
                                    text: temp,
                                    fontSize: 14,
                                    color: AppColors.white,
                                    fw: FontWeight.w600,
                                  ),
                                  const SizedBox(width: 8),
                                  inter(
                                    text: condition,
                                    fontSize: 12,
                                    color: AppColors.white.withOpacity(0.8),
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
                },
              ),
              
              SizedBox(height: screenHeight * 0.01),
              
              // Trip Cards
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTripCard('assets/swizerland1.png', 'Switzerland', '12–15 Jan, 2026'),
                    _buildTripCard('assets/swizerland2.png', 'Switzerland', '12–15 Jan, 2026'),
                    _buildTripCard('assets/swizerland3.png', 'Switzerland', '12–15 Jan, 2026'),
                  ],
                ),
              ),
              
              SizedBox(height: screenHeight * 0.02),

              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 5,
                  horizontal: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    popintext(
                      text: 'Other Guiders',
                      fontSize: 24,
                      color: AppColors.black,
                      fw: FontWeight.w600,
                    ),
                    Image.asset('assets/icon.png'),
                  ],
                ),
              ),

              // Grid view builder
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

                  return RefreshIndicator(
                    onRefresh: () async {
                      setState(() {});
                    },
                    child: GridView.builder(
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

                        return Flexible(
                          child: Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(12),
                                      ),
                                      child: Image.asset(
                                        'assets/swizerland3.png',
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        height: 120,
                                      ),
                                    ),
                                    Positioned(
                                      top: 10,
                                      left: 10,
                                      child: Row(
                                        children: [
                                          ClipOval(
                                            child: Image.asset(
                                              'assets/maria.png',
                                              height: 28,
                                              width: 28,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              inter(
                                                text: 'Planned by',
                                                fontSize: 10,
                                                color: Colors.white,
                                              ),
                                              SizedBox(
                                                width: 90,
                                                child: inter(
                                                  text: trip.username,
                                                  fontSize: 12,
                                                  color: Colors.white,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Icon(
                                        Icons.favorite_outline,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8.0,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          popintext(
                                            text: trip.location.toString(),
                                            fontSize: 12,
                                            color: AppColors.black,
                                            fw: FontWeight.w500,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          SizedBox(width: screenWidth * 0.06),
                                          popintext(
                                            text: trip.members.toString(),
                                            fontSize: 12,
                                            color: AppColors.grey,
                                            fw: FontWeight.w400,
                                          ),
                                          const SizedBox(width: 4),
                                          Image.asset(
                                            'assets/personicon.png',
                                            color: AppColors.grey,
                                            height: 14,
                                          ),
                                        ],
                                      ),
                                      inter(
                                        text:
                                            '${trip.startDate.day}-${trip.startDate.month}-${trip.startDate.year}',
                                        fontSize: 12,
                                        color: AppColors.grey,
                                        fw: FontWeight.w400,
                                      ),
                                      SizedBox(height: screenHeight * 0.01),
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
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTripCard(String imagePath, String title, String date) {
    return Card(
      child: Column(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
                child: Image.asset(
                  imagePath,
                  width: 120,
                  height: 100,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: IconButton(
                  onPressed: () {},
                  icon: Icon(
                    Icons.keyboard_arrow_down_sharp,
                    size: 30,
                    color: AppColors.white,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ✅ Show Weather with condition
                FutureBuilder<CurrentWeatherModel>(
                  future: WeatherApi.getCurrentWeather(),
                  builder: (context, weatherSnapshot) {
                    if (weatherSnapshot.hasData) {
                      final weather = weatherSnapshot.data!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _getWeatherIcon(weather.condition),
                              const SizedBox(width: 4),
                              inter(
                                text: '${weather.temperature.toStringAsFixed(0)}°C',
                                fontSize: 12,
                                color: AppColors.black,
                                fw: FontWeight.w600,
                              ),
                            ],
                          ),
                          inter(
                            text: weather.condition, // ✅ Shows "Patchy rain nearby"
                            fontSize: 10,
                            color: AppColors.grey,
                            fw: FontWeight.w400,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
                const SizedBox(height: 4),
                inter(
                  text: title,
                  fontSize: 14,
                  color: AppColors.black,
                  fw: FontWeight.w500,
                ),
                inter(
                  text: date,
                  fontSize: 12,
                  color: AppColors.grey,
                  fw: FontWeight.w400,
                ),
                inter(
                  text: '2d left',
                  fontSize: 12,
                  color: AppColors.grey,
                  fw: FontWeight.w400,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}