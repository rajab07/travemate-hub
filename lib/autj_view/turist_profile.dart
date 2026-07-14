import 'dart:io';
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

class TuristProfile extends StatefulWidget {
  const TuristProfile({super.key});

  @override
  State<TuristProfile> createState() => _TuristProfilePageState();
}

class _TuristProfilePageState extends State<TuristProfile> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();

  String? _userId;
  String? _userName;
  String? _userEmail;
  String? _userPhone;
  String? _userRole;
  String? _profileImageUrl;
  File? _selectedImage;
  bool _isLoading = true;
  int _pastTrips = 0;
  int _activeTrips = 0;
  int _countries = 0;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);

    try {
      final user = _auth.currentUser;
      print('🔍 Current User: ${user?.uid}, ${user?.email}, ${user?.displayName}');
      
      if (user != null) {
        _userId = user.uid;
        _userEmail = user.email ?? '';
        
        // ✅ First, try to get from Firebase Auth displayName
        if (user.displayName != null && user.displayName!.isNotEmpty) {
          setState(() {
            _userName = user.displayName!;
          });
          print('✅ Using Auth displayName: ${user.displayName}');
        }

        // ✅ Then try to get from Firestore
        try {
          // Check both collections
          DocumentSnapshot? userDoc;
          
          // Try 'users' collection first
          userDoc = await _firestore.collection('users').doc(_userId).get();
          
          // If not found, try 'signupuser' collection
          if (!userDoc.exists) {
            userDoc = await _firestore.collection('signupuser').doc(_userId).get();
          }
          
          print('📄 Firestore document exists: ${userDoc.exists}');
          
          if (userDoc.exists) {
            final data = userDoc.data() as Map<String, dynamic>;
            print('📄 Firestore data: $data');
            
            setState(() {
              // ✅ Try multiple field names
              _userName = data['name'] ?? 
                          data['displayName'] ?? 
                          data['username'] ?? 
                          _userName ?? 
                          user.displayName ?? 
                          user.email?.split('@').first ?? 
                          'User';
              _userPhone = data['phone'] ?? data['phoneNumber'] ?? '';
              _userRole = data['role'] ?? data['userType'] ?? 'traveller';
              _profileImageUrl = data['profileImage'] ?? data['photoURL'] ?? '';
            });
            print('✅ Name from Firestore: $_userName');
            print('✅ Role from Firestore: $_userRole');
          } else {
            // ✅ If no Firestore doc, create one with default data
            print('⚠️ No Firestore document found, creating one...');
            await _createUserDocument(user);
          }
        } catch (e) {
          print('❌ Firestore error: $e');
          // Keep Auth displayName as fallback
        }

        // Load stats
        await _loadUserStats();
      }
    } catch (e) {
      print('❌ Error loading user data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _createUserDocument(User user) async {
    try {
      final userName = user.displayName ?? 
                       user.email?.split('@').first ?? 
                       'User';
      
      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': userName,
        'username': userName,
        'displayName': userName,
        'email': user.email ?? '',
        'phone': '',
        'phoneNumber': '',
        'role': 'traveller',
        'userType': 'traveller',
        'profileImage': '',
        'photoURL': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      
      setState(() {
        _userName = userName;
        _userEmail = user.email ?? '';
        _userRole = 'traveller';
        _profileImageUrl = '';
      });
      
      print('✅ User document created with name: $userName');
    } catch (e) {
      print('❌ Error creating user document: $e');
      // Keep existing data from Auth
    }
  }

  Future<void> _loadUserStats() async {
    try {
      // Count trips where user is a member
      final tripsSnapshot = await _firestore
          .collection('created_trip_by_guide')
          .where('members', isEqualTo: _userId)
          .get();
      
      setState(() {
        _pastTrips = tripsSnapshot.docs.length;
        _activeTrips = tripsSnapshot.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['isActive'] == true;
        }).length;
      });

      // Count unique countries (placeholder)
      setState(() {
        _countries = 18;
      });
    } catch (e) {
      print('Error loading user stats: $e');
    }
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? pickedImage = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 500,
        maxHeight: 500,
        imageQuality: 80,
      );

      if (pickedImage != null) {
        setState(() {
          _selectedImage = File(pickedImage.path);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile image selected! Tap Edit to save.'),
            backgroundColor: AppColors.blueascent,
          ),
        );
      }
    } catch (e) {
      print('Error picking image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking image: $e'),
          backgroundColor: AppColors.red,
        ),
      );
    }
  }

  void _navigateToEditProfile() {
    if (_userId != null && _userName != null && _userEmail != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SarahEditProfile(
            userId: _userId!,
            name: _userName!,
            email: _userEmail!,
            phoneNumber: _userPhone ?? '',
            profileImageUrl: _profileImageUrl ?? '', uid: '', user: appUser,
          ),
        ),
      ).then((_) => _loadUserData());
    }
  }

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
                            
                            // ✅ Profile Image - Clickable to change
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              child: GestureDetector(
                                onTap: _pickAndUploadImage,
                                child: Stack(
                                  children: [
                                    CircleAvatar(
                                      radius: 60,
                                      backgroundColor: Colors.grey[200],
                                      backgroundImage: _selectedImage != null
                                          ? FileImage(_selectedImage!)
                                          : _profileImageUrl != null && _profileImageUrl!.isNotEmpty
                                              ? NetworkImage(_profileImageUrl!)
                                              : const AssetImage('assets/sarah.png') as ImageProvider,
                                      child: _profileImageUrl == null && _selectedImage == null
                                          ? Icon(
                                              Icons.person,
                                              size: 60,
                                              color: Colors.grey[400],
                                            )
                                          : null,
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: AppColors.blueascent,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 2,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.camera_alt,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            
                            // ✅ Show REAL User Name from Firestore
                            popintext(
                              text: _userName ?? 'User',
                              fontSize: 18,
                              color: AppColors.black,
                              fw: FontWeight.w600,
                            ),
                            
                            // ✅ Show REAL User Email
                            inter(
                              text: _userEmail ?? 'No email',
                              fontSize: 14,
                              color: AppColors.black,
                              fw: FontWeight.w400,
                            ),
                            
                            // User Role Badge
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
                            
                            // ✅ Edit Profile Button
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
                            
                            // Stats
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _buildStatColumn(_pastTrips.toString(), 'Past Trips'),
                                  _buildStatColumn(_activeTrips.toString(), 'Active Trips'),
                                  _buildStatColumn(_countries.toString(), 'Countries'),
                                ],
                              ),
                            ),
                            SizedBox(height: screenHeight * 0.02),
                          ],
                        ),
                      ),
                    ),
                    
                    SizedBox(height: screenHeight * 0.02),

                    // View History
                    TextButton(
                      onPressed: () {
                        // Navigate to history
                      },
                      child: inter(
                        text: ' History',
                        fontSize: 18,
                        color: AppColors.blueascent,
                        fw: FontWeight.w400,
                      ),
                    ),
                    
                    SizedBox(height: screenHeight * 0.03),
                    
                    // Settings List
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

                    // Logout Button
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
                    
                    // Version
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
}