import 'dart:io';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:turist_app/autj_view/chat_bort.dart';
import 'package:turist_app/autj_view/privacy_policy.dart';
import 'package:turist_app/autj_view/sarah_edit_profile.dart';
import 'package:turist_app/autj_view/traveller_bottom_sheet.dart';
import 'package:turist_app/classes/edit_profile.dart';
import 'package:turist_app/components/inter_text.dart';
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/repository/auth_repo.dart';
import 'package:turist_app/utils/app_colors.dart';
import 'package:turist_app/widjets/login_sacreen/login_sacreen.dart';

class GuiderProfile extends StatefulWidget {
  const GuiderProfile({super.key});

  @override
  State<GuiderProfile> createState() => _GuiderProfilePageState();
}

class _GuiderProfilePageState extends State<GuiderProfile> {
  // ============================================================
  // 🔷 FIREBASE INSTANCES
  // ============================================================
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();

  // ============================================================
  // 🔷 USER DATA VARIABLES
  // ============================================================
  String? _userId;
  String? _userName;
  String? _userEmail;
  String? _userPhone;
  String? _userRole;
  String? _profileImageBase64;
  File? _selectedImage;
  bool _isLoading = true;
  bool _isUploading = false;
  int _pastTrips = 0;
  int _activeTrips = 0;
  int _countries = 0;

  // ============================================================
  // 🔷 STATIC METHODS - Can be used anywhere in the app
  // ============================================================

  static Future<String?> getUserProfileImage(String userId) async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('profiles')
          .doc(userId)
          .get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        return data['image'] ?? '';
      }
      return null;
    } catch (e) {
      print('❌ Error getting user profile image: $e');
      return null;
    }
  }

  static Widget buildUserImage({
    required String userId,
    double radius = 30,
    VoidCallback? onTap,
  }) {
    return FutureBuilder<String?>(
      future: getUserProfileImage(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return CircleAvatar(
            radius: radius,
            backgroundColor: Colors.grey[200],
            child: const CircularProgressIndicator(strokeWidth: 2),
          );
        }

        if (snapshot.hasData && snapshot.data != null && snapshot.data!.isNotEmpty) {
          try {
            final bytes = base64Decode(snapshot.data!);
            return GestureDetector(
              onTap: onTap,
              child: CircleAvatar(
                radius: radius,
                backgroundImage: MemoryImage(bytes),
                backgroundColor: Colors.grey[200],
              ),
            );
          } catch (e) {
            print('❌ Error decoding image: $e');
            return _buildDefaultUserImage(radius, onTap);
          }
        }

        return _buildDefaultUserImage(radius, onTap);
      },
    );
  }

  static Widget _buildDefaultUserImage(double radius, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: Colors.grey[200],
        child: Icon(Icons.person, size: radius * 0.8, color: Colors.grey[400]),
      ),
    );
  }

  // ============================================================
  // 🔷 LIFECYCLE METHODS
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // ============================================================
  // 🔷 LOAD USER DATA
  // ============================================================

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);

    try {
      final user = _auth.currentUser;

      if (user != null) {
        _userId = user.uid;
        _userEmail = user.email ?? '';

        print('🔍 Loading user data for: $_userId');

        _userName = await _loadUserName();
        print('✅ User name: $_userName');

        await _loadProfileFromFirestore();
        await _loadUserInfoFromFirestore();
        await _loadUserStats(); // ✅ This now counts past and active trips
      }
    } catch (e) {
      print('❌ Error loading user data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadProfileFromFirestore() async {
    try {
      if (_userId == null) return;

      print('🔍 Loading profile from Firestore for user: $_userId');

      DocumentSnapshot doc = await _firestore
          .collection('profiles')
          .doc(_userId!)
          .get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        print('📄 Profile data found: ${data.keys}');

        final imageBase64 = data['image'] ?? '';

        if (imageBase64.isNotEmpty && mounted) {
          setState(() {
            _profileImageBase64 = imageBase64;
          });
          print('✅ Profile image loaded from Firestore (length: ${imageBase64.length})');
        } else {
          print('⚠️ No profile image found in Firestore');
        }
      } else {
        print('⚠️ No profile document found - will create on upload');
      }
    } catch (e) {
      print('❌ Error loading profile from Firestore: $e');
    }
  }

  Future<void> _loadUserInfoFromFirestore() async {
    try {
      if (_userId == null) return;

      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(_userId!)
          .get();

      if (!userDoc.exists) {
        userDoc = await _firestore
            .collection('signupuser')
            .doc(_userId!)
            .get();
      }

      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        setState(() {
          _userPhone = data['phone'] ?? data['phoneNumber'] ?? '';
          _userRole = data['role'] ?? data['userType'] ?? 'guide';
        });
        print('✅ User info loaded from Firestore');
      }
    } catch (e) {
      print('❌ Error loading user info: $e');
    }
  }

  Future<String> _loadUserName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'Guider';

    final snapshot = await FirebaseFirestore.instance
        .collection('signupuser')
        .doc(user.uid)
        .get();
    final data = snapshot.data();
    final name = data?['name']?.toString().trim();
    if (name != null && name.isNotEmpty) {
      print('✅ Name from signupuser: $name');
      return name;
    }

    if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
      print('✅ Name from displayName: ${user.displayName}');
      return user.displayName!.trim();
    }

    final email = user.email;
    if (email != null && email.contains('@')) {
      final emailName = email.split('@').first;
      print('✅ Name from email: $emailName');
      return emailName;
    }

    return 'Guider';
  }

  /// ✅ Load user stats - Count past and active trips from created_trip_by_guide
 /// ✅ Load user stats - Count past and active trips
Future<void> _loadUserStats() async {
  try {
    if (_userId == null) {
      print('⚠️ User ID is null, skipping trip stats');
      setState(() {
        _pastTrips = 0;
        _activeTrips = 0;
        _countries = 0;
      });
      return;
    }

    print('🔍 Loading trip stats for user: $_userId');

    // Get current date
    final DateTime now = DateTime.now();
    print('📅 Current date: ${now.day}/${now.month}/${now.year}');

    // ✅ Query trips from created_trip_by_guide collection
    // Change this to .get() without where to see ALL trips
    final QuerySnapshot tripsSnapshot = await _firestore
        .collection('created_trip_by_guide')
        .where('userId', isEqualTo: _userId)  // Keep this for user-specific trips
        // .get();  // Use this for ALL trips
        .get();

    print('📊 Total trips found: ${tripsSnapshot.docs.length}');

    int pastCount = 0;
    int activeCount = 0;

    if (tripsSnapshot.docs.isEmpty) {
      print('⚠️ No trips found');
      setState(() {
        _pastTrips = 0;
        _activeTrips = 0;
        _countries = 0;
      });
      return;
    }

    for (var doc in tripsSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      
      print('📍 Trip location: ${data['location'] ?? 'Unknown'}');
      print('📅 End date: ${data['endDate']}');
      
      Timestamp? endDateTimestamp = data['endDate'] as Timestamp?;
      
      if (endDateTimestamp != null) {
        final DateTime endDate = endDateTimestamp.toDate();
        final String formattedEndDate = '${endDate.day}/${endDate.month}/${endDate.year}';
        
        if (endDate.isBefore(now)) {
          pastCount++;
          print('  ✅ PAST TRIP - Ended on: $formattedEndDate');
        } else {
          activeCount++;
          print('  ✅ ACTIVE TRIP - Ends on: $formattedEndDate');
        }
      } else {
        print('  ⚠️ No endDate found, checking isActive flag');
        final bool isActive = data['isActive'] ?? false;
        if (isActive) {
          activeCount++;
          print('  ✅ ACTIVE TRIP (by flag)');
        } else {
          pastCount++;
          print('  ✅ PAST TRIP (by flag)');
        }
      }
    }

    setState(() {
      _pastTrips = pastCount;
      _activeTrips = activeCount;
      _countries = 0; // You can calculate this differently
    });

    print('✅ FINAL STATS - Past trips: $_pastTrips, Active trips: $_activeTrips');

  } catch (e) {
    print('❌ Error loading user stats: $e');
    print('❌ Stack trace: ${StackTrace.current}');
    setState(() {
      _pastTrips = 0;
      _activeTrips = 0;
      _countries = 0;
    });
  }
}

  // ============================================================
  // 🔷 PICK & UPLOAD IMAGE TO FIRESTORE
  // ============================================================

  Future<void> _pickAndUploadImage() async {
    if (_userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please wait, loading user data...'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final XFile? pickedImage = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 300,
        maxHeight: 300,
        imageQuality: 70,
      );

      if (pickedImage == null) {
        print('⚠️ User cancelled image selection');
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Image Selected'),
          duration: Duration(seconds: 1),
        ),
      );

      final File imageFile = File(pickedImage.path);
      final bytes = await imageFile.readAsBytes();
      final String base64Image = base64Encode(bytes);

      print('🔄 Image converted to base64 (length: ${base64Image.length})');

      setState(() {
        _selectedImage = imageFile;
        _isUploading = true;
      });

      String username = await _loadUserName();

      print('💾 Saving to Firestore profiles collection...');
      
      Map<String, dynamic> profileData = {
        'uid': _userId,
        'username': username,
        'email': _userEmail ?? '',
        'image': base64Image,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      DocumentSnapshot doc = await _firestore
          .collection('profiles')
          .doc(_userId)
          .get();
      
      if (!doc.exists) {
        profileData['createdAt'] = FieldValue.serverTimestamp();
      }

      await _firestore
          .collection('profiles')
          .doc(_userId)
          .set(profileData);

      print('✅ Profile uploaded to Firestore successfully!');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Profile Uploaded Successfully'),
            backgroundColor: AppColors.blueascent,
            duration: Duration(seconds: 2),
          ),
        );
      }

      setState(() {
        _profileImageBase64 = base64Image;
        _selectedImage = null;
        _isUploading = false;
      });

      print('✅ UI updated with new image');

    } catch (e) {
      print('❌ Error uploading image: $e');
      setState(() {
        _selectedImage = null;
        _isUploading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ============================================================
  // 🔷 REMOVE PROFILE IMAGE
  // ============================================================

  Future<void> _removeProfileImage() async {
    try {
      if (_userId == null) return;

      print('🗑️ Removing profile image for user: $_userId');

      await _firestore
          .collection('profiles')
          .doc(_userId)
          .update({
            'image': '',
            'updatedAt': FieldValue.serverTimestamp(),
          });

      setState(() {
        _profileImageBase64 = '';
      });

      print('✅ Profile image removed from Firestore');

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

  // ============================================================
  // 🔷 NAVIGATION
  // ============================================================

  void _navigateToEditProfile() {
    if (_userId != null && _userName != null && _userEmail != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SarahEditProfile(
            uid: _userId!,
            name: _userName!,
            email: _userEmail!,
            phoneNumber: _userPhone ?? '',
            profileImageUrl: _profileImageBase64 ?? '',
            user: appUser,
            userId: _userId!,
          ),
        ),
      ).then((_) => _loadUserData());
    }
  }

  // ============================================================
  // 🔷 SHOW IMAGE OPTIONS DIALOG
  // ============================================================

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

  // ============================================================
  // 🔷 UI BUILDERS
  // ============================================================

  ImageProvider _getImageFromBase64(String? base64String) {
    if (base64String != null && base64String.isNotEmpty) {
      try {
        final bytes = base64Decode(base64String);
        return MemoryImage(bytes);
      } catch (e) {
        print('❌ Error decoding base64: $e');
        return const AssetImage('assets/guider.png') as ImageProvider;
      }
    }
    return const AssetImage('assets/guider.png') as ImageProvider;
  }

  ImageProvider _getProfileImage() {
    if (_selectedImage != null) {
      return FileImage(_selectedImage!);
    } else if (_profileImageBase64 != null && _profileImageBase64!.isNotEmpty) {
      return _getImageFromBase64(_profileImageBase64);
    } else {
      return const AssetImage('assets/guider.png') as ImageProvider;
    }
  }

  // ============================================================
  // 🔷 WIDGETS
  // ============================================================

  Widget _buildStatColumn(String number, String label) {
    return Column(
      children: [
        popintext(
          text: number,
          fontSize: 24,
          color: AppColors.blueascent,
          fw: FontWeight.w700,
        ),
        inter(
          text: label,
          fontSize: 14,
          color: AppColors.grey,
          fw: FontWeight.w400,
        ),
      ],
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.grey),
      title: inter(
        text: title,
        fontSize: 14,
        color: AppColors.black,
        fw: FontWeight.w400,
      ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.grey),
      onTap: onTap,
    );
  }

  // ============================================================
  // 🔷 MAIN BUILD METHOD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                child: Column(
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  onPressed: () {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const TravellerBottomSheet(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.arrow_back),
                                ),
                                SizedBox(width: screenWidth * 0.3),
                                popintext(
                                  text: 'Profile',
                                  fontSize: 16,
                                  color: AppColors.black,
                                  fw: FontWeight.w600,
                                ),
                              ],
                            ),

                            // =============================================
                            // 🔷 PROFILE IMAGE
                            // =============================================
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              child: Stack(
                                children: [
                                  GestureDetector(
                                    onTap: _isUploading ? null : _showImageOptionsDialog,
                                    child: CircleAvatar(
                                      radius: 60,
                                      backgroundColor: Colors.grey[200],
                                      backgroundImage: _getProfileImage(),
                                      child: (_profileImageBase64 == null || _profileImageBase64!.isEmpty) && _selectedImage == null
                                          ? Icon(
                                              Icons.person,
                                              size: 60,
                                              color: Colors.grey[400],
                                            )
                                          : null,
                                    ),
                                  ),
                                  if (_isUploading)
                                    Container(
                                      width: 120,
                                      height: 120,
                                      decoration: BoxDecoration(
                                        color: Colors.black.withOpacity(0.5),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Center(
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: _isUploading ? Colors.grey : AppColors.blueascent,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        ),
                                      ),
                                      child: _isUploading
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.camera_alt,
                                              color: Colors.white,
                                              size: 18,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            popintext(
                              text: _userName ?? 'User',
                              fontSize: 18,
                              color: AppColors.black,
                              fw: FontWeight.w600,
                            ),

                            inter(
                              text: _userEmail ?? 'No email',
                              fontSize: 14,
                              color: AppColors.black,
                              fw: FontWeight.w400,
                            ),

                            if (_userRole != null)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _userRole == 'guide'
                                      ? AppColors.blueascent.withOpacity(0.1)
                                      : AppColors.green.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: inter(
                                  text: _userRole!.toUpperCase(),
                                  fontSize: 12,
                                  color: _userRole == 'guide'
                                      ? AppColors.blueascent
                                      : AppColors.green,
                                  fw: FontWeight.w600,
                                ),
                              ),

                            SizedBox(height: screenHeight * 0.02),

                            ElevatedButton(
                              onPressed: _navigateToEditProfile,
                              style: ElevatedButton.styleFrom(
                                fixedSize: Size(196, 48),
                                backgroundColor: AppColors.white,
                                foregroundColor: AppColors.blueascent,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: const BorderSide(
                                    color: Colors.blue,
                                    width: 2,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.edit_outlined,
                                    color: AppColors.blueascent,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  inter(
                                    text: 'Edit Profile',
                                    fontSize: 15,
                                    color: AppColors.blueascent,
                                    fw: FontWeight.w400,
                                  ),
                                ],
                              ),
                            ),

                            SizedBox(height: screenHeight * 0.08),

                            // =============================================
                            // 🔷 STATS - Past and Active Trips
                            // =============================================
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _buildStatColumn(
                                    _pastTrips.toString(), 
                                    'Past Trips'
                                  ),
                                  _buildStatColumn(
                                    _activeTrips.toString(), 
                                    'Active Trips'
                                  ),
                                  _buildStatColumn(
                                    _countries.toString(), 
                                    'Countries'
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: screenHeight * 0.02),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: screenHeight * 0.02),

                    TextButton(
                      onPressed: () {},
                      child: inter(
                        text: ' History',
                        fontSize: 18,
                        color: AppColors.blueascent,
                        fw: FontWeight.w400,
                      ),
                    ),

                    SizedBox(height: screenHeight * 0.03),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                         
                          _buildSettingsTile(
                            icon: Icons.help_outline,
                            title: 'Help & Support',
                            onTap: () {
                               Navigator.pushReplacement(
          // ignore: use_build_context_synchronously
          context,
          MaterialPageRoute(builder: (_) => const ChatBort()),
        );
                            },
                          ),
                          _buildSettingsTile(
                            icon: Icons.privacy_tip_outlined,
                            title: 'Privacy Policy',
                            onTap: () {
                               Navigator.pushReplacement(
          // ignore: use_build_context_synchronously
          context,
          MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
        );
                            },
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: screenHeight * 0.05),

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        fixedSize: Size(screenWidth * 0.4, 45),
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        await AuthRepo().logout();
                        if (mounted) {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LoginSacreen(),
                            ),
                            (route) => false,
                          );
                        }
                      },
                      child: const Text(
                        "Logout",
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.red,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    SizedBox(height: screenHeight * 0.06),

                    inter(
                      text: 'TravelMate Hub v1.0.0',
                      fontSize: 14,
                      color: const Color.fromARGB(103, 0, 0, 0),
                      fw: FontWeight.w400,
                    ),

                    Container(height: screenHeight * 0.08),
                  ],
                ),
              ),
      ),
    );
  }
}