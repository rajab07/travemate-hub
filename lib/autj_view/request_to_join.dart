import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:turist_app/model/trip_model.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:turist_app/components/inter_text.dart';
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/repository/creat_trip_repo.dart';
import 'package:turist_app/utils/app_colors.dart';
import 'package:turist_app/model/currentweather_model.dart';
import 'package:turist_app/model/forecastweather_model.dart';
import 'package:turist_app/services/weather_api.dart';

class RequesttojoinTripDetails extends StatefulWidget {
  const RequesttojoinTripDetails({super.key});

  @override
  State<RequesttojoinTripDetails> createState() => _RequesttojoinTripDetailsState();
}

class _RequesttojoinTripDetailsState extends State<RequesttojoinTripDetails> {
  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Current user data
  String? currentUserId;
  String? currentUserName;
  String? currentUserPhone;
  String? currentUserRole;

  // Default WhatsApp number
  final String defaultWhatsAppNumber = '923116319668';

  @override
  void initState() {
    super.initState();
    _getCurrentUserData();
  }

  /// Get current user data from Firebase
  Future<void> _getCurrentUserData() async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        currentUserId = user.uid;
        
        DocumentSnapshot userDoc = await _firestore
            .collection('users')
            .doc(currentUserId)
            .get();
        
        if (userDoc.exists) {
          final data = userDoc.data() as Map<String, dynamic>;
          setState(() {
            currentUserName = data['name'] ?? data['username'] ?? 'User';
            currentUserPhone = data['phone'] ?? '';
            currentUserRole = data['role'] ?? 'traveller';
          });
        }
      }
    } catch (e) {
      print('Error getting user data: $e');
    }
  }

  /// Send join request notification to ALL users with opposite role
  Future<void> _sendJoinRequestToAll({
    required String tripId,
    required String tripLocation,
    required String tripCreatorName,
  }) async {
    try {
      // Determine which role to send notifications to
      String targetRole = currentUserRole == 'guide' ? 'traveller' : 'guide';
      
      // Fetch all users with the target role
      QuerySnapshot usersSnapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: targetRole)
          .get();
      
      if (usersSnapshot.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No $targetRole available to notify'),
            backgroundColor: AppColors.red,
          ),
        );
        return;
      }

      // Determine notification type and message
      String notificationType;
      String message;
      
      if (currentUserRole == 'guide' && targetRole == 'traveller') {
        notificationType = 'guide_join_request';
        message = 'A guide wants to join your trip to $tripLocation';
      } else {
        notificationType = 'join_request';
        message = 'A traveller wants to join your trip to $tripLocation';
      }

      // Send notification to each user with target role
      for (var userDoc in usersSnapshot.docs) {
        final userData = userDoc.data() as Map<String, dynamic>;
        final receiverId = userDoc.id;
        final receiverName = userData['name'] ?? userData['username'] ?? 'User';
        final receiverPhone = userData['phone'] ?? '';
        final receiverRole = userData['role'] ?? targetRole;

        // Skip self
        if (receiverId == currentUserId) continue;

        await _firestore.collection('notifications').add({
          'type': notificationType,
          'senderId': currentUserId,
          'senderName': currentUserName ?? 'User',
          'senderPhone': currentUserPhone ?? '',
          'senderRole': currentUserRole ?? 'traveller',
          'receiverId': receiverId,
          'receiverName': receiverName,
          'receiverPhone': receiverPhone,
          'receiverRole': receiverRole,
          'tripId': tripId,
          'tripLocation': tripLocation,
          'tripCreatorName': tripCreatorName,
          'message': message,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Show success dialog
      _showNotificationSentDialog(
        roleCount: usersSnapshot.docs.length,
        targetRole: targetRole,
      );
    } catch (e) {
      print('Error sending notifications: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sending request: $e'),
          backgroundColor: AppColors.red,
        ),
      );
    }
  }

  /// Show notification sent dialog
  void _showNotificationSentDialog({
    required int roleCount,
    required String targetRole,
  }) {
    String roleText = targetRole == 'guide' ? 'Guides' : 'Travellers';
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: popintext(
            text: 'Notification Sent!',
            fontSize: 18,
            color: AppColors.black,
            fw: FontWeight.w600,
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                inter(
                  text: 'Your request has been sent to $roleCount $roleText.',
                  fontSize: 14,
                  color: AppColors.grey,
                  fw: FontWeight.w400,
                  maxLines: 10,
                  overflow: TextOverflow.visible,
                ),
                const SizedBox(height: 8),
                inter(
                  text: 'They will review your request and get back to you.',
                  fontSize: 14,
                  color: AppColors.grey,
                  fw: FontWeight.w400,
                  maxLines: 10,
                  overflow: TextOverflow.visible,
                ),
                const SizedBox(height: 12),
                inter(
                  text: 'Would you like to contact them on WhatsApp?',
                  fontSize: 14,
                  color: AppColors.black,
                  fw: FontWeight.w500,
                  maxLines: 10,
                  overflow: TextOverflow.visible,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Request sent successfully!'),
                    backgroundColor: AppColors.green,
                  ),
                );
              },
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.all(AppColors.red),
              ),
              child: inter(
                text: 'No',
                fontSize: 14,
                color: AppColors.white,
                fw: FontWeight.w600,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _openWhatsApp();
              },
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.all(AppColors.green),
              ),
              child: inter(
                text: 'Yes',
                fontSize: 14,
                color: AppColors.white,
                fw: FontWeight.w600,
              ),
            ),
          ],
        );
      },
    );
  }

  /// Open WhatsApp
  void _openWhatsApp() async {
    String phoneNumber = currentUserPhone ?? defaultWhatsAppNumber;
    String cleanedNumber = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (cleanedNumber.isEmpty) {
      cleanedNumber = defaultWhatsAppNumber;
    }
    
    if (!cleanedNumber.startsWith('92') && !cleanedNumber.startsWith('+')) {
      cleanedNumber = '92$cleanedNumber';
    }
    
    cleanedNumber = cleanedNumber.replaceAll('+', '');
    
    final String message = 'Hello! I have sent a request to join your trip. Let\'s connect! 😊';
    final Uri whatsappUri = Uri.parse(
      'https://wa.me/$cleanedNumber?text=${Uri.encodeComponent(message)}'
    );
    
    try {
      if (await canLaunchUrl(whatsappUri)) {
        await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp is not installed')),
        );
      }
    } catch (e) {
      print('Error opening WhatsApp: $e');
    }
  }

  /// Show join trip confirmation dialog
  void _showJoinTripDialog({
    required String tripId,
    required String tripLocation,
    required String tripCreatorName,
  }) {
    // ✅ Only validate tripId and location (no creator ID validation)
    if (tripId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Cannot join trip: Trip ID is missing'),
          backgroundColor: AppColors.red,
        ),
      );
      return;
    }

    if (tripLocation.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Cannot join trip: Location information is missing'),
          backgroundColor: AppColors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: popintext(
            text: 'Join Trip',
            fontSize: 18,
            color: AppColors.black,
            fw: FontWeight.w600,
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                inter(
                  text: 'Are you sure you want to join this trip to $tripLocation?',
                  fontSize: 14,
                  color: AppColors.grey,
                  fw: FontWeight.w400,
                  maxLines: 10,
                  overflow: TextOverflow.visible,
                ),
                const SizedBox(height: 8),
                inter(
                  text: 'Your request will be sent to all ${currentUserRole == 'guide' ? 'travellers' : 'guides'}!',
                  fontSize: 12,
                  color: AppColors.blueascent,
                  fw: FontWeight.w500,
                  maxLines: 10,
                  overflow: TextOverflow.visible,
                ),
                const SizedBox(height: 8),
                inter(
                  text: 'Trip created by: $tripCreatorName',
                  fontSize: 12,
                  color: AppColors.grey,
                  fw: FontWeight.w400,
                  maxLines: 10,
                  overflow: TextOverflow.visible,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.all(AppColors.red),
              ),
              child: inter(
                text: 'Cancel',
                fontSize: 14,
                color: AppColors.white,
                fw: FontWeight.w600,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _sendJoinRequestToAll(
                  tripId: tripId,
                  tripLocation: tripLocation,
                  tripCreatorName: tripCreatorName,
                );
              },
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.all(AppColors.green),
              ),
              child: inter(
                text: 'Join',
                fontSize: 14,
                color: AppColors.white,
                fw: FontWeight.w600,
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back)
        ),
        titleSpacing: screenWidth * 0.0,
        title: popintext(
          text: 'Trip Details',
          fontSize: 16,
          color: AppColors.black,
          fw: FontWeight.w600
        ),
        actions: const [Icon(Icons.more_vert_outlined)],
      ),
      body: FutureBuilder<List<Trip>>(
        future: CreatTripRepo().activeTripsGet(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          
          final trips = snapshot.data ?? [];
          if (trips.isEmpty) {
            return const Center(child: Text('No active trips found'));
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            itemCount: trips.length,
            itemBuilder: (context, index) {
              final trip = trips[index];

              // ✅ Get trip info from the model
              String tripId = trip.tripId;
              String tripLocation = trip.location;
              String tripCreatorName = trip.username;
              int memberCount = trip.members;
              DateTime startDate = trip.startDate;
              DateTime endDate = trip.endDate;

              // Debug print
              print('🔍 Trip $index - ID: $tripId, Location: $tripLocation, Creator: $tripCreatorName');

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    clipBehavior: Clip.hardEdge,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)
                    ),
                    child: Stack(
                      children: [
                        Image.asset(
                          'assets/swizerland.png',
                          width: double.infinity,
                          fit: BoxFit.cover,
                          height: 150,
                        ),
                        Positioned(
                          left: 16,
                          top: 16,
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.asset(
                                  'assets/maria.png',
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover
                                ),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  inter(
                                    text: 'Planned by',
                                    fontSize: 12,
                                    color: AppColors.white,
                                    fw: FontWeight.w400
                                  ),
                                  inter(
                                    text: tripCreatorName,
                                    fontSize: 12,
                                    color: AppColors.white,
                                    fw: FontWeight.w600
                                  ),
                                ]
                              )
                            ]
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Location
                  ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: popintext(
                      text: tripLocation,
                      fontSize: 16,
                      color: AppColors.black,
                      fw: FontWeight.w600
                    ),
                    trailing: FutureBuilder<CurrentWeatherModel>(
                      future: WeatherApi.getCurrentWeather(),
                      builder: (context, snap) {
                        if (snap.hasData) {
                          final w = snap.data!;
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              inter(
                                text: '${w.temperature.toStringAsFixed(0)}°',
                                fontSize: 14,
                                color: AppColors.grey,
                                fw: FontWeight.w400
                              ),
                              const SizedBox(width: 8),
                              Image.network(
                                w.icon,
                                width: 24,
                                height: 24,
                                errorBuilder: (c, e, s) => Icon(
                                  Icons.wb_cloudy_outlined,
                                  color: AppColors.grey
                                ),
                              ),
                            ]
                          );
                        }
                        return Icon(Icons.wb_cloudy_outlined, color: AppColors.grey);
                      },
                    ),
                  ),
                  
                  // Dates
                  ListTile(
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: inter(
                      text: '${startDate.day} to ${endDate.day}-${endDate.month}-${endDate.year}',
                      fontSize: 14,
                      color: AppColors.grey,
                      fw: FontWeight.w400,
                    ),
                  ),
                  
                  // Members
                  ListTile(
                    leading: const Icon(Icons.person_3_outlined),
                    title: Row(
                      children: [
                        popintext(
                          text: memberCount.toString(),
                          fontSize: 14,
                          color: AppColors.grey,
                          fw: FontWeight.w400,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        inter(
                          text: ' Member${memberCount > 1 ? 's' : ''}',
                          fontSize: 14,
                          color: AppColors.grey,
                          fw: FontWeight.w400,
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Join Button
                  SizedBox(
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        // ✅ Check if user is the creator (using username comparison)
                        if (currentUserName == tripCreatorName) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('You are the creator of this trip!'),
                              backgroundColor: AppColors.blueascent,
                            ),
                          );
                          return;
                        }
                        
                        // ✅ Validate trip info
                        if (tripId.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('❌ Trip ID is missing. Cannot join.'),
                              backgroundColor: AppColors.red,
                            ),
                          );
                          return;
                        }
                        
                        if (tripLocation.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('❌ Location information is missing.'),
                              backgroundColor: AppColors.red,
                            ),
                          );
                          return;
                        }
                        
                        print('✅ Joining trip - ID: $tripId, Location: $tripLocation, Creator: $tripCreatorName');
                        
                        _showJoinTripDialog(
                          tripId: tripId,
                          tripLocation: tripLocation,
                          tripCreatorName: tripCreatorName,
                        );
                      },
                      icon: const Icon(Icons.message, color: Colors.white),
                      label: currentUserName == tripCreatorName
                        ? const Text(
                            'Your Trip',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600
                            ),
                          )
                        : const Text(
                            'Join Trip',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600
                            ),
                          ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: currentUserName == tripCreatorName 
                          ? AppColors.grey 
                          : AppColors.blueascent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              );
            },
          );
        },
      ),
    );
  }
}