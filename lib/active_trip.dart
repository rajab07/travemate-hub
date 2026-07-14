import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:turist_app/autj_view/michal_turist_profile.dart';
import 'package:turist_app/autj_view/notification_page.dart';
import 'package:turist_app/autj_view/request_to_join.dart';
import 'package:turist_app/components/custom_text_button.dart';
import 'package:turist_app/components/inter_text.dart';
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/repository/creat_trip_repo.dart';
import 'package:turist_app/model/trip_model.dart';
import 'package:turist_app/utils/app_colors.dart';

class ActiveTrip extends StatefulWidget {
  const ActiveTrip({super.key});

  @override
  State<ActiveTrip> createState() => _ActiveTripState();
}

class _ActiveTripState extends State<ActiveTrip> {
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => MichalTuristProfile()),
              );
            },
            child: ClipOval(
              child: Image.asset('assets/guider.png', fit: BoxFit.cover),
            ),
          ),
        ),
        title: Center(
          child: popintext(
            text: 'Hello! Michal',
            fontSize: 16,
            color: AppColors.black,
            fw: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => NotificationPage()),
              );
            },
          ),
        ],
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                popintext(
                  text: 'Active Trips',
                  fontSize: 24,
                  color: AppColors.black,
                  fw: FontWeight.w600,
                ),
              ],
            ),
          ),

          Expanded(
            child: FutureBuilder<List<Trip>>(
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
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  itemCount: trips.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.62,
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
                              // ✅ Trip Image - Load from Firestore
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(12),
                                ),
                                child: _buildTripImage(trip.tripImageBase64),
                              ),

                              // User info overlay
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                      child: ClipOval(
                                        child: Image.asset(
                                          'assets/maria.png',
                                          width: 36,
                                          height: 36,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),

                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          inter(
                                            text: 'Planned by',
                                            fontSize: 12,
                                            color: AppColors.white,
                                            fw: FontWeight.w400,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          inter(
                                            text: trip.username ?? 'Unknown',
                                            fontSize: 12,
                                            color: AppColors.white,
                                            fw: FontWeight.w400,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: popintext(
                                        text: trip.location.toString(),
                                        fontSize: 12,
                                        color: AppColors.black,
                                        fw: FontWeight.w500,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    popintext(
                                      text: trip.members.toString(),
                                      fontSize: 12,
                                      color: AppColors.grey,
                                      fw: FontWeight.w400,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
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
                                      '${trip.startDate.day} to ${trip.endDate.day}-${trip.endDate.month}-${trip.endDate.year}',
                                  fontSize: 12,
                                  color: AppColors.grey,
                                  fw: FontWeight.w400,
                                ),

                                Row(
                                  children: [
                                    popintext(
                                      text: '\$${trip.perPersonExpense}',
                                      fontSize: 16,
                                      color: AppColors.green,
                                      fw: FontWeight.w600,
                                    ),
                                    const SizedBox(width: 6),
                                    inter(
                                      text: 'per per..',
                                      fontSize: 14,
                                      color: AppColors.grey,
                                      fw: FontWeight.w400,
                                    ),
                                  ],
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
          ),
        ],
      ),
    );
  }

  /// ✅ Build trip image from base64 or show dummy
  Widget _buildTripImage(String? imageBase64) {
    if (imageBase64 != null && imageBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(imageBase64);
        return Image.memory(
          bytes,
          width: double.infinity,
          height: 120,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _buildDummyImage();
          },
        );
      } catch (e) {
        print('❌ Error decoding trip image: $e');
        return _buildDummyImage();
      }
    }
    return _buildDummyImage();
  }

  /// ✅ Dummy/Placeholder image
  Widget _buildDummyImage() {
    return Container(
      height: 120,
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
              size: 40,
              color: AppColors.blueascent.withOpacity(0.5),
            ),
            const SizedBox(height: 4),
            inter(
              text: 'No Image',
              fontSize: 12,
              color: AppColors.grey.withOpacity(0.7),
              fw: FontWeight.w400,
            ),
          ],
        ),
      ),
    );
  }
}