import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:turist_app/autj_view/notification_page.dart';
import 'package:turist_app/autj_view/request_to_join.dart';
import 'package:turist_app/autj_view/tourist_dashbord.dart';
import 'package:turist_app/components/inter_text.dart';
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/repository/creat_trip_repo.dart';
import 'package:turist_app/model/trip_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:turist_app/utils/app_colors.dart';
import 'package:turist_app/services/weather_api.dart';
import 'package:turist_app/model/currentweather_model.dart';
import 'package:image_picker/image_picker.dart';

class GuiderDashboard extends StatefulWidget {
  const GuiderDashboard({super.key});

  @override
  State<GuiderDashboard> createState() => _GuiderDashboardState();
}

bool isFavorite = false;

class _GuiderDashboardState extends State<GuiderDashboard> {
  late final Future<String> _userNameFuture;
  String? _userId;
  String? _userEmail;
  String? _profileImageBase64;
  bool _isImageLoading = true;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _userNameFuture = _loadUserName();
    _loadProfileImageFromFirestore();
    markAllAsRead();
  }

  Future<void> _loadProfileImageFromFirestore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _userId = user.uid;
      _userEmail = user.email;
      
      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser == null) return;

        _userId = currentUser.uid;
        _userEmail = currentUser.email;

        DocumentSnapshot<Map<String, dynamic>> userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(_userId)
            .get();

        if (!userDoc.exists) {
          userDoc = await FirebaseFirestore.instance
              .collection('signupuser')
              .doc(_userId)
              .get();
        }

        if (userDoc.exists) {
          final data = userDoc.data() as Map<String, dynamic>;
          final imageBase64 = data['user_image'] ?? data['profileImage'] ?? data['photoURL'] ?? '';

          if (imageBase64.isNotEmpty && mounted) {
            setState(() {
              _profileImageBase64 = imageBase64;
              _isImageLoading = false;
            });
          } else {
            await _createUserProfileDocument();
            setState(() {
              _isImageLoading = false;
            });
          }
        } else {
          await _createUserProfileDocument();
          setState(() {
            _isImageLoading = false;
          });
        }
      } catch (e) {
        print('❌ Error loading profile image: $e');
        setState(() {
          _isImageLoading = false;
        });
      }
    }
  }

  Future<void> _createUserProfileDocument() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || _userId == null) return;

      String userName = await _loadUserName();

      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_userId)
          .get();

      if (!userDoc.exists) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(_userId)
            .set({
              'uid': _userId,
              'name': userName,
              'email': _userEmail ?? '',
              'role': 'guide',
              'profileImage': '',
              'photoURL': '',
              'user_image': '',
              'createdAt': FieldValue.serverTimestamp(),
            });
      }

      DocumentSnapshot signupDoc = await FirebaseFirestore.instance
          .collection('signupuser')
          .doc(_userId)
          .get();

      if (!signupDoc.exists) {
        await FirebaseFirestore.instance
            .collection('signupuser')
            .doc(_userId)
            .set({
              'uid': _userId,
              'name': userName,
              'email': _userEmail ?? '',
              'role': 'guide',
              'profileImage': '',
              'photoURL': '',
              'user_image': '',
              'createdAt': FieldValue.serverTimestamp(),
            });
      }
    } catch (e) {
      print('❌ Error creating user profile document: $e');
    }
  }

  Future<void> _saveProfileImageToFirestore(String base64Image) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_userId)
          .set({
            'profileImage': base64Image,
            'photoURL': base64Image,
            'user_image': base64Image,
          }, SetOptions(merge: true));
      
      await FirebaseFirestore.instance
          .collection('signupuser')
          .doc(_userId)
          .set({
            'profileImage': base64Image,
            'photoURL': base64Image,
            'user_image': base64Image,
          }, SetOptions(merge: true));
    } catch (e) {
      print('❌ Error saving profile image to Firestore: $e');
      throw e;
    }
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? pickedImage = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 300,
        maxHeight: 300,
        imageQuality: 70,
      );

      if (pickedImage != null) {
        final File imageFile = File(pickedImage.path);
        final bytes = await imageFile.readAsBytes();
        final base64String = base64Encode(bytes);
        
        setState(() {
          _isImageLoading = true;
        });

        await _saveProfileImageToFirestore(base64String);
        
        setState(() {
          _profileImageBase64 = base64String;
          _isImageLoading = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Profile image updated successfully!'),
              backgroundColor: AppColors.blueascent,
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Error picking/uploading image: $e');
      setState(() {
        _isImageLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showImageOptionsDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library, color: AppColors.blueascent),
                title: const Text('Change Profile Picture'),
                onTap: () {
                  Navigator.pop(context);
                  _pickAndUploadImage();
                },
              ),
              if (_profileImageBase64 != null && _profileImageBase64!.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text('Remove Profile Picture', style: TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(context);
                    _removeProfileImage();
                  },
                ),
              ListTile(
                leading: const Icon(Icons.close),
                title: const Text('Cancel'),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _removeProfileImage() async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_userId)
          .set({
            'profileImage': '',
            'photoURL': '',
            'user_image': '',
          }, SetOptions(merge: true));
      
      await FirebaseFirestore.instance
          .collection('signupuser')
          .doc(_userId)
          .set({
            'profileImage': '',
            'photoURL': '',
            'user_image': '',
          }, SetOptions(merge: true));
      
      setState(() {
        _profileImageBase64 = '';
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile image removed'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      print('❌ Error removing profile image: $e');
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

  Widget _buildProfileImage() {
    if (_isImageLoading) {
      return const ClipOval(
        child: SizedBox(
          width: 40,
          height: 40,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    
    if (_profileImageBase64 != null && _profileImageBase64!.isNotEmpty) {
      try {
        final bytes = base64Decode(_profileImageBase64!);
        return ClipOval(
          child: InkWell(
            onTap: _showImageOptionsDialog,
            child: Image.memory(
              bytes,
              width: 40,
              height: 40,
              fit: BoxFit.cover,
            ),
          ),
        );
      } catch (e) {
        return _buildDefaultProfileImage();
      }
    }
    
    return _buildDefaultProfileImage();
  }

  Widget _buildDefaultProfileImage() {
    return ClipOval(
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.blueascent.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.person,
                size: 20,
                color: AppColors.blueascent.withOpacity(0.5),
              ),
              const SizedBox(height: 2),
              inter(
                text: 'No Image',
                fontSize: 8,
                color: AppColors.grey.withOpacity(0.6),
                fw: FontWeight.w400,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTripImage(String? imageBase64) {
    if (imageBase64 != null && imageBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(imageBase64);
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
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

  Widget _buildSmallTripImage(String? imageBase64, {double height = 100, double width = 120}) {
    if (imageBase64 != null && imageBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(imageBase64);
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          child: Image.memory(
            bytes,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                child: Container(
                  height: height,
                  width: width,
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
                    child: Icon(
                      Icons.trip_origin,
                      size: 30,
                      color: AppColors.blueascent.withOpacity(0.5),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      } catch (e) {
        print('❌ Error decoding trip image: $e');
      }
    }

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      child: Container(
        height: height,
        width: width,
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
          child: Icon(
            Icons.trip_origin,
            size: 30,
            color: AppColors.blueascent.withOpacity(0.5),
          ),
        ),
      ),
    );
  }

  Widget _buildDummyImage() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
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


  String _formatTripDateRange(DateTime start, DateTime end) {
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];

    final startMonth = monthNames[start.month - 1];
    final endMonth = monthNames[end.month - 1];

    if (start.month == end.month && start.year == end.year) {
      return '${start.day}–${end.day} $startMonth, ${end.year}';
    }

    return '${start.day} $startMonth – ${end.day} $endMonth, ${end.year}';
  }

  Widget _buildScheduledTripCard(BuildContext context, Trip trip, double screenWidth) {
    final dateRange = _formatTripDateRange(trip.startDate, trip.endDate);

    return Card(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSmallTripImage(trip.tripImageBase64, height: 100, width: 120),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                inter(
                  text: trip.location.isNotEmpty ? trip.location : 'Unknown Location',
                  fontSize: 10,
                  color: AppColors.black,
                  fw: FontWeight.w100,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                inter(
                  text: dateRange,
                  fontSize: 12,
                  color: AppColors.grey,
                  fw: FontWeight.w100,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                inter(
                  text: '2d left',
                  fontSize: 12,
                  color: AppColors.grey,
                  fw: FontWeight.w100,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: _buildProfileImage(),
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
                                  Expanded(
                                    child: inter(
                                      text: 'Maria Joe',
                                      fontSize: 16,
                                      color: AppColors.white,
                                      fw: FontWeight.w400,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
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
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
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
                                  Expanded(
                                    child: inter(
                                      text: condition,
                                      fontSize: 12,
                                      color: AppColors.white.withOpacity(0.8),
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
                      ],
                    ),
                  );
                },
              ),
              
              SizedBox(height: screenHeight * 0.01),
              
              FutureBuilder<List<Trip>>(
                future: CreatTripRepo().activeTripsGet(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return SizedBox(
                      height: 160,
                      child: const Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return SizedBox(
                      height: 160,
                      child: const Center(child: Text('No upcoming trips found')),
                    );
                  }

                  final trips = snapshot.data!;

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: trips
                          .map((trip) => Padding(
                                padding: EdgeInsets.only(right: screenWidth * 0.03),
                                child: _buildScheduledTripCard(context, trip, screenWidth),
                              ))
                          .toList(),
                    ),
                  );
                },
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
                    Icon(Icons.people, color: AppColors.grey),
                  ],
                ),
              ),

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

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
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
                                _buildTripImage(trip.tripImageBase64),
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ClipOval(
                                        child: Container(
                                          width: 28,
                                          height: 28,
                                          decoration: const BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.person,
                                            size: 16,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          inter(
                                            text: 'Planned by',
                                            fontSize: 10,
                                            color: Colors.white,
                                            fw: FontWeight.w400,
                                          ),
                                          SizedBox(
                                            width: 60,
                                            child: inter(
                                              text: trip.username.isNotEmpty ? trip.username : 'Unknown',
                                              fontSize: 10,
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
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: Icon(
                                    Icons.favorite_outline,
                                    color: Colors.white,
                                    size: 18,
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
                                      const SizedBox(width: 2),
                                      Icon(
                                        Icons.person,
                                        size: 12,
                                        color: AppColors.grey,
                                      ),
                                    ],
                                  ),
                                  inter(
                                    text:
                                        '${trip.startDate.day} to ${trip.endDate.day}-${trip.endDate.month}-${trip.endDate.year}',
                                    fontSize: 10,
                                    color: AppColors.grey,
                                    fw: FontWeight.w400,
                                  ),
                                  Row(
                                    children: [
                                      popintext(
                                        text: '\$${trip.perPersonExpense}',
                                        fontSize: 14,
                                        color: AppColors.green,
                                        fw: FontWeight.w600,
                                      ),
                                      const SizedBox(width: 4),
                                      inter(
                                        text: 'per per..',
                                        fontSize: 12,
                                        color: AppColors.grey,
                                        fw: FontWeight.w400,
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: screenHeight * 0.015),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 28,
                                    child: ElevatedButton(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                RequesttojoinTripDetails(),
                                          ),
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.blueascent,
                                        padding: EdgeInsets.zero,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                      child: const Text(
                                        'Join',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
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
            ],
          ),
        ),
      ),
    );
  }
}