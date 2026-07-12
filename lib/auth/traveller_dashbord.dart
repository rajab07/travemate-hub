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

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            // mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Container(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),

                // main card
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

              //card end
              SizedBox(height: 10),

              //shedile trip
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

                  // final trips = snapshot.data!;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,

                      child: Row(
                        children: [
                          Column(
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
                                child: Container(
                                  height: screenHeight * 0.2,
                                  width: screenWidth * 0.6,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    image: DecorationImage(
                                      image: AssetImage('assets/tokyo.png'),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                              popintext(
                                text: 'Tokyo, Japan',
                                fontSize: 16,
                                color: AppColors.black,
                                fw: FontWeight.w600,
                              ),
                              Row(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(right: 20),
                                    child: popintext(
                                      text: '12–15 March, 2025',
                                      fontSize: 14,
                                      color: AppColors.grey,
                                    ),
                                  ),
                                  // SizedBox(width: screenWidth * 0.02),
                                  popintext(
                                    text: '26℃',
                                    fontSize: 14,
                                    color: AppColors.grey,
                                  ),
                                  Image.asset('assets/cloud.png'),
                                ],
                              ),
                              Row(
                                children: [
                                  popintext(
                                    text: 'Planned by ',
                                    fontSize: 14,
                                    color: AppColors.grey,
                                    fw: FontWeight.w400,
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(right: 10),
                                    child: customtext(
                                      text: ' Mr. john Smith ',
                                      fontSize: 14,
                                      color: AppColors.grey,
                                      fw: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(width: screenWidth * 0.0001),

                                  popintext(
                                    text: '12 ',
                                    fontSize: 14,
                                    color: AppColors.grey,
                                    fw: FontWeight.w400,
                                  ),
                                  Image.asset(
                                    'assets/personicon.png',
                                    color: AppColors.grey,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          SizedBox(width: screenWidth * 0.08),

                          Column(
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
                                child: Container(
                                  height: screenHeight * 0.2,
                                  width: screenWidth * 0.6,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    image: DecorationImage(
                                      image: AssetImage('assets/bali.png'),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                              customtext(
                                text: 'Bali, Indonesia',
                                fontSize: 16,
                                color: AppColors.black,
                                fw: FontWeight.w600,
                              ),
                              Row(
                                children: [
                                  customtext(
                                    text: '12–15 March, 2025',
                                    fontSize: 14,
                                    color: AppColors.grey,
                                  ),
                                  SizedBox(width: screenWidth * 0.04),
                                  customtext(
                                    text: '26℃',
                                    fontSize: 14,
                                    color: AppColors.grey,
                                  ),
                                  Image.asset('assets/cloud.png'),
                                ],
                              ),
                              Row(
                                children: [
                                  customtext(
                                    text: 'Planned by ',
                                    fontSize: 14,
                                    color: AppColors.grey,
                                    fw: FontWeight.w400,
                                  ),
                                  customtext(
                                    text: ' Mr. john Smith ',
                                    fontSize: 14,
                                    color: AppColors.grey,
                                    fw: FontWeight.w600,
                                  ),

                                  customtext(
                                    text: '12 ',
                                    fontSize: 14,
                                    color: AppColors.grey,
                                    fw: FontWeight.w400,
                                  ),
                                  Image.asset(
                                    'assets/personicon.png',
                                    color: AppColors.grey,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );

                  // return GridView.builder(
                  //   shrinkWrap: true,
                  //   physics: NeverScrollableScrollPhysics(),
                  //   padding: const EdgeInsets.symmetric(horizontal: 10),
                  //   itemCount: trips.length,
                  //   gridDelegate:
                  //       const SliverGridDelegateWithFixedCrossAxisCount(
                  //         crossAxisCount: 2,
                  //         childAspectRatio: 0.62,
                  //         crossAxisSpacing: 10,
                  //         mainAxisSpacing: 10,
                  //       ),
                  //   itemBuilder: (context, index) {
                  //     final trip = trips[index];

                  //     return Card(
                  //       shape: RoundedRectangleBorder(
                  //         borderRadius: BorderRadius.circular(12),
                  //       ),
                  //       child: Column(
                  //         crossAxisAlignment: CrossAxisAlignment.start,
                  //         children: [
                  //           Stack(
                  //             children: [
                  //               Stack(
                  //                 children: [
                  //                   ClipRRect(
                  //                     borderRadius:
                  //                         BorderRadiusGeometry.circular(15),
                  //                     child: Image.asset(
                  //                       'assets/swizerland3.png',
                  //                       fit: BoxFit.cover,
                  //                       width: double.infinity,
                  //                       height: 120,
                  //                     ),
                  //                   ),

                  //                   Padding(
                  //                     padding: const EdgeInsets.symmetric(
                  //                       vertical: 10,
                  //                     ),
                  //                     child: Row(
                  //                       crossAxisAlignment:
                  //                           CrossAxisAlignment.start,
                  //                       children: [
                  //                         Padding(
                  //                           padding: const EdgeInsets.symmetric(
                  //                             horizontal: 10,
                  //                           ),
                  //                           child: ClipOval(
                  //                             child: Image.asset(
                  //                               'assets/maria.png',
                  //                             ),
                  //                           ),
                  //                         ),
                  //                         Column(
                  //                           children: [
                  //                             inter(
                  //                               text: 'Planned by ',
                  //                               fontSize: 12,
                  //                               color: AppColors.white,
                  //                               fw: FontWeight.w400,
                  //                             ),

                  //                             inter(
                  //                               text:
                  //                                   trip?.username.toString() ??
                  //                                   '',
                  //                               fontSize: 12,
                  //                               color: AppColors.white,
                  //                               fw: FontWeight.w400,
                  //                             ),
                  //                           ],
                  //                         ),
                  //                       ],
                  //                     ),
                  //                   ),
                  //                 ],
                  //               ),

                  //               // Positioned(
                  //               //   top: 8,
                  //               //   right: 8,
                  //               //   child: Expanded(
                  //               //     child: IconButton(
                  //               //       onPressed: () {},
                  //               //       icon: Icon(
                  //               //         Icons.favorite_outline,
                  //               //         color: AppColors.white,
                  //               //       ),
                  //               //     ),
                  //               //   ),
                  //               // ),
                  //             ],
                  //           ),

                  //           Padding(
                  //             padding: const EdgeInsets.symmetric(
                  //               horizontal: 15,
                  //             ),
                  //             child: Column(
                  //               crossAxisAlignment: CrossAxisAlignment.start,
                  //               children: [
                  //                 Row(
                  //                   children: [
                  //                     popintext(
                  //                       text: trip?.location.toString() ?? '',
                  //                       fontSize: 16,
                  //                       color: AppColors.black,
                  //                       fw: FontWeight.w600,
                  //                     ),
                  //                   ],
                  //                 ),

                  //                 inter(
                  //                   text:
                  //                       '${trip!.startDate.day} to ${trip.endDate.day}-${trip.endDate.month}-${trip.endDate.year}',

                  //                   fontSize: 12,
                  //                   color: AppColors.grey,
                  //                   fw: FontWeight.w400,
                  //                 ),

                  //                 SizedBox(height: screenHeight * 0.02),
                  //                 Center(
                  //                   child: CustomButton(
                  //                     title: 'Join',
                  //                     onPressed: () {
                  //                       Navigator.push(
                  //                         context,
                  //                         MaterialPageRoute(
                  //                           builder: (_) =>
                  //                               RequesttojoinTripDetails(),
                  //                         ),
                  //                       );
                  //                     },
                  //                     bgColor: AppColors.blueascent,
                  //                   ),
                  //                 ),
                  //               ],
                  //             ),
                  //           ),
                  //         ],
                  //       ),
                  //     );
                  //   },
                  // );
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

                                // Positioned(
                                //   top: 8,
                                //   right: 8,
                                //   child: Expanded(
                                //     child: IconButton(
                                //       onPressed: () {},
                                //       icon: Icon(
                                //         Icons.favorite_outline,
                                //         color: AppColors.white,
                                //       ),
                                //     ),
                                //   ),
                                // ),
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

              // Padding(
              //   padding: const EdgeInsets.symmetric(horizontal: 20),
              //   child: Row(
              //     children: [
              //       Card(
              //         child: Column(
              //           children: [
              //             Stack(
              //               children: [
              //                 Container(
              //                   width: 150,
              //                   height: 120,
              //                   decoration: BoxDecoration(
              //                     borderRadius: BorderRadius.circular(10),
              //                     image: DecorationImage(
              //                       image: AssetImage('assets/swizerland3.png'),
              //                       fit: BoxFit.cover,
              //                     ),
              //                   ),

              //                   child: Padding(
              //                     padding: const EdgeInsets.symmetric(
              //                       vertical: 10,
              //                     ),
              //                     child: Row(
              //                       crossAxisAlignment:
              //                           CrossAxisAlignment.start,

              //                       children: [
              //                         Padding(
              //                           padding: const EdgeInsets.symmetric(
              //                             horizontal: 10,
              //                           ),
              //                           child: Padding(
              //                             padding: const EdgeInsets.only(
              //                               top: 10,
              //                             ),
              //                             child: ClipOval(
              //                               child: Image.asset(
              //                                 'assets/maria.png',
              //                               ),
              //                             ),
              //                           ),
              //                         ),
              //                         Column(
              //                           children: [
              //                             customtext(
              //                               text: 'Planned by ',
              //                               fontSize: 12,
              //                               color: AppColors.white,
              //                               fw: FontWeight.w400,
              //                             ),
              //                             customtext(
              //                               text: 'Maria Joe ',
              //                               fontSize: 12,
              //                               color: AppColors.white,
              //                               fw: FontWeight.w400,
              //                             ),
              //                           ],
              //                         ),
              //                         Expanded(
              //                           child: IconButton(
              //                             onPressed: () {},
              //                             icon: Icon(
              //                               Icons.favorite_outline,
              //                               color: AppColors.white,
              //                             ),
              //                           ),
              //                         ),
              //                       ],
              //                     ),
              //                   ),
              //                 ),
              //               ],
              //             ),

              //             Row(
              //               mainAxisAlignment: MainAxisAlignment.start,
              //               children: [
              //                 popintext(
              //                   text: 'Swiss Alps',
              //                   fontSize: 16,
              //                   color: AppColors.black,
              //                   fw: FontWeight.w600,
              //                 ),
              //                 SizedBox(width: screenWidth * 0.03),
              //                 popintext(
              //                   text: '12',
              //                   fontSize: 14,
              //                   color: AppColors.grey,
              //                   fw: FontWeight.w400,
              //                 ),
              //               ],
              //             ),
              //             popintext(
              //               text: '12–15 Jan, 2026',
              //               fontSize: 14,
              //               color: AppColors.grey,
              //               fw: FontWeight.w400,
              //             ),

              //             SizedBox(height: screenHeight * 0.02),
              //             SizedBox(
              //               height: screenHeight * 0.055,
              //               width: screenWidth * 0.4,
              //               child: ElevatedButton(
              //                 onPressed: () {
              //                   Navigator.push(
              //                     context,
              //                     MaterialPageRoute(
              //                       builder: (context) => guideBottomSheet(),
              //                     ),
              //                   );
              //                 },
              //                 style: ElevatedButton.styleFrom(
              //                   backgroundColor: AppColors.blueascent,
              //                   foregroundColor: AppColors.white,
              //                   shape: RoundedRectangleBorder(
              //                     borderRadius: BorderRadius.circular(17),
              //                   ),
              //                   elevation: 0,
              //                 ),
              //                 child: Row(
              //                   mainAxisAlignment: MainAxisAlignment.center,
              //                   children: [
              //                     popintext(
              //                       text: 'Join',
              //                       fontSize: 12,
              //                       color: AppColors.white,
              //                       fw: .w500,
              //                     ),
              //                     SizedBox(width: 6),
              //                     Icon(Icons.arrow_forward),
              //                   ],
              //                 ),
              //               ),
              //             ),
              //             Container(height: screenHeight * 0.02),
              //           ],
              //         ),
              //       ),

              //       SizedBox(width: screenWidth * 0.01),
              //       Card(
              //         child: Column(
              //           children: [
              //             Stack(
              //               children: [
              //                 Container(
              //                   width: 150,
              //                   height: 120,
              //                   decoration: BoxDecoration(
              //                     borderRadius: BorderRadius.circular(10),
              //                     image: DecorationImage(
              //                       image: AssetImage('assets/swiiss.png'),
              //                       fit: BoxFit.cover,
              //                     ),
              //                   ),

              //                   child: Padding(
              //                     padding: const EdgeInsets.symmetric(
              //                       vertical: 10,
              //                     ),
              //                     child: Row(
              //                       crossAxisAlignment:
              //                           CrossAxisAlignment.start,

              //                       children: [
              //                         Padding(
              //                           padding: const EdgeInsets.symmetric(
              //                             horizontal: 10,
              //                           ),
              //                           child: Padding(
              //                             padding: const EdgeInsets.only(
              //                               top: 10,
              //                             ),
              //                             child: ClipOval(
              //                               child: Image.asset(
              //                                 'assets/maria.png',
              //                               ),
              //                             ),
              //                           ),
              //                         ),
              //                         Column(
              //                           children: [
              //                             customtext(
              //                               text: 'Planned by ',
              //                               fontSize: 12,
              //                               color: AppColors.white,
              //                               fw: FontWeight.w400,
              //                             ),
              //                             customtext(
              //                               text: 'Maria Joe ',
              //                               fontSize: 12,
              //                               color: AppColors.white,
              //                               fw: FontWeight.w400,
              //                             ),
              //                           ],
              //                         ),
              //                         // SizedBox(width: screenWidth * 0.012),
              //                         Expanded(
              //                           child: IconButton(
              //                             onPressed: () {},
              //                             icon: Icon(
              //                               Icons.favorite_outline,
              //                               color: AppColors.white,
              //                             ),
              //                           ),
              //                         ),
              //                       ],
              //                     ),
              //                   ),
              //                 ),
              //               ],
              //             ),

              //             Row(
              //               mainAxisAlignment: MainAxisAlignment.start,
              //               children: [
              //                 popintext(
              //                   text: 'Swiss Alps',
              //                   fontSize: 16,
              //                   color: AppColors.black,
              //                   fw: FontWeight.w600,
              //                 ),
              //                 SizedBox(width: screenWidth * 0.03),
              //                 popintext(
              //                   text: '12',
              //                   fontSize: 14,
              //                   color: AppColors.grey,
              //                   fw: FontWeight.w400,
              //                 ),
              //               ],
              //             ),
              //             popintext(
              //               text: '12–15 Jan, 2026',
              //               fontSize: 14,
              //               color: AppColors.grey,
              //               fw: FontWeight.w400,
              //             ),

              //             SizedBox(height: screenHeight * 0.02),
              //             SizedBox(
              //               height: screenHeight * 0.055,
              //               width: screenWidth * 0.4,
              //               child: ElevatedButton(
              //                 onPressed: () {
              //                   Navigator.push(
              //                     context,
              //                     MaterialPageRoute(
              //                       builder: (context) => guideBottomSheet(),
              //                     ),
              //                   );
              //                 },
              //                 style: ElevatedButton.styleFrom(
              //                   backgroundColor: AppColors.blueascent,
              //                   foregroundColor: AppColors.white,
              //                   shape: RoundedRectangleBorder(
              //                     borderRadius: BorderRadius.circular(17),
              //                   ),
              //                   elevation: 0,
              //                 ),
              //                 child: Row(
              //                   mainAxisAlignment: MainAxisAlignment.center,
              //                   children: [
              //                     popintext(
              //                       text: 'Join',
              //                       fontSize: 12,
              //                       color: AppColors.white,
              //                       fw: .w500,
              //                     ),
              //                     SizedBox(width: 6),
              //                     Icon(Icons.arrow_forward),
              //                   ],
              //                 ),
              //               ),
              //             ),
              //             Container(height: screenHeight * 0.02),
              //           ],
              //         ),
              //       ),
              //     ],
              //   ),
              // ),
              Container(height: screenHeight * 0.04),
            ],
          ),
        ),
      ),
    );
  }
}
