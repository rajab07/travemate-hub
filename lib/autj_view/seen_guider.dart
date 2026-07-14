import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:turist_app/autj_view/request_to_join.dart';
import 'package:turist_app/components/custom_text_button.dart';
import 'package:turist_app/components/inter_text.dart';
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/repository/creat_trip_repo.dart';
import 'package:turist_app/utils/app_colors.dart';
import 'package:turist_app/model/trip_model.dart';

class SeenGuider extends StatefulWidget {
  const SeenGuider({super.key});

  @override
  State<SeenGuider> createState() => _SeenGuiderState();
}

class _SeenGuiderState extends State<SeenGuider> {
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 20),
        child: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: screenHeight * 0.04),
              
              // Active Trips Heading
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 5,
                  horizontal: 10,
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
                    Image.asset('assets/icon.png'),
                  ],
                ),
              ),

              // Grid View - Active Trips from Firestore
              FutureBuilder<List<Trip>>(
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
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      itemCount: trips.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.7,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemBuilder: (context, index) {
                        final trip = trips[index];
                        return _buildTripCard(trip, screenHeight, screenWidth);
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

  // ✅ Build trip image from base64
  Widget _buildTripImage(String? imageBase64) {
    if (imageBase64 != null && imageBase64.isNotEmpty) {
      try {
        // Remove data URL prefix if present
        String imageData = imageBase64;
        if (imageData.contains(',')) {
          imageData = imageData.split(',').last;
        }
        
        final bytes = base64Decode(imageData);
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(12),
          ),
          child: Image.memory(
            bytes,
            width: double.infinity,
            height: 120,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return _buildDummyImage();
            },
          ),
        );
      } catch (e) {
        print('❌ Error decoding trip image: $e');
        return _buildDummyImage();
      }
    }
    return _buildDummyImage();
  }

  // ✅ Dummy/Placeholder image
  Widget _buildDummyImage() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(12),
      ),
      child: Container(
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
      ),
    );
  }

  // ✅ Trip Card
  Widget _buildTripCard(Trip trip, double screenHeight, double screenWidth) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              // Trip Image from Firestore
              _buildTripImage(trip.tripImageBase64),
              
              // User Info Overlay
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        inter(
                          text: 'Planned by',
                          fontSize: 10,
                          color: Colors.white,
                          fw: FontWeight.w400,
                        ),
                        SizedBox(
                          width: 90,
                          child: inter(
                            text: trip.username ?? 'Unknown',
                            fontSize: 12,
                            color: Colors.white,
                            fw: FontWeight.w400,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Favorite Icon
              Positioned(
                top: 8,
                right: 8,
                child: Icon(
                  Icons.favorite_outline,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ],
          ),
          
          // Trip Details
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: popintext(
                        text: trip.location?.toString() ?? 'Unknown',
                        fontSize: 12,
                        color: AppColors.black,
                        fw: FontWeight.w500,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    popintext(
                      text: trip.members?.toString() ?? '0',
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
                
                // Date
                inter(
                  text: '${trip.startDate.day}-${trip.startDate.month}-${trip.startDate.year}',
                  fontSize: 12,
                  color: AppColors.grey,
                  fw: FontWeight.w400,
                ),
                
                SizedBox(height: screenHeight * 0.01),
                
                // Join Button
                Center(
                  child: CustomButton(
                    title: 'Join',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RequesttojoinTripDetails(),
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
  }
}