import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:turist_app/classes/sarah_model_class.dart';
import 'dart:io';
import 'package:turist_app/components/inter_text.dart';
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/utils/app_colors.dart';

class SarahEditProfile extends StatefulWidget {
  final String uid;
  final String name;
  final String email;
  final String phoneNumber;
  final String? profileImageUrl;

  const SarahEditProfile({
    super.key,
    required this.uid,
    required this.name,
    required this.email,
    required this.phoneNumber,
    this.profileImageUrl, required AppUser user, required String userId,
  });

  @override
  State<SarahEditProfile> createState() => _SarahEditProfileState();
}

class _SarahEditProfileState extends State<SarahEditProfile> {
  late TextEditingController nameController;
  late TextEditingController emailController;
  late TextEditingController phoneController;
  late TextEditingController currentPasswordController;
  late TextEditingController newPasswordController;

  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  String? _profileImageUrl;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.name);
    emailController = TextEditingController(text: widget.email);
    phoneController = TextEditingController(text: widget.phoneNumber);
    currentPasswordController = TextEditingController();
    newPasswordController = TextEditingController();
    _profileImageUrl = widget.profileImageUrl;
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    currentPasswordController.dispose();
    newPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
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
            content: Text('Image selected! Click Save to update.'),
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

  /// Re-authenticate user before sensitive changes
  Future<void> _reAuthenticate() async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception("No user logged in");
      }
      
      final String password = currentPasswordController.text.trim();
      if (password.isEmpty) {
        throw Exception("Please enter your current password");
      }
      
      final String? userEmail = user.email;
      if (userEmail == null || userEmail.isEmpty) {
        throw Exception("User email not found");
      }
      
      final AuthCredential credential = EmailAuthProvider.credential(
        email: userEmail,
        password: password,
      );
      
      await user.reauthenticateWithCredential(credential);
      print("✅ User re-authenticated successfully");
    } catch (e) {
      throw Exception("Current password is incorrect");
    }
  }

  /// Update email in Firebase Auth with verification
  Future<void> _updateEmailInAuth(String newEmail) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception("No user logged in");
      }
      
      if (!_isValidEmail(newEmail)) {
        throw Exception("Please enter a valid email address");
      }
      
      if (user.email == newEmail) {
        return;
      }
      
      await user.verifyBeforeUpdateEmail(newEmail);
      print("✅ Verification email sent to: $newEmail");
      
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw Exception("Please re-authenticate to update email");
      } else if (e.code == 'email-already-in-use') {
        throw Exception("This email is already registered");
      } else if (e.code == 'invalid-email') {
        throw Exception("Invalid email format");
      } else {
        throw Exception(e.message ?? "Failed to send verification email");
      }
    } catch (e) {
      throw Exception("Failed to send verification email: ${e.toString()}");
    }
  }

  /// Update password in Firebase Auth
  Future<void> _updatePasswordInAuth(String newPassword) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception("No user logged in");
      }
      
      if (newPassword.length < 6) {
        throw Exception("Password must be at least 6 characters");
      }
      
      await user.updatePassword(newPassword);
      print("✅ Password updated successfully");
      
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw Exception("Please re-authenticate to update password");
      } else if (e.code == 'weak-password') {
        throw Exception("Password is too weak. Must be at least 6 characters");
      } else {
        throw Exception(e.message ?? "Failed to update password");
      }
    } catch (e) {
      throw Exception("Failed to update password: ${e.toString()}");
    }
  }

  /// Update Firestore with all user data
  Future<void> _updateFirestore({
    required String name,
    required String email,
    required String phoneNumber,
    String? imageUrl,
  }) async {
    try {
      if (widget.uid.isEmpty) {
        throw Exception("User ID is empty");
      }
      
      Map<String, dynamic> updateData = {
        'name': name,
        'username': name,
        'displayName': name,
        'email': email,
        'phone': phoneNumber,
        'phoneNumber': phoneNumber,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (imageUrl != null && imageUrl.isNotEmpty) {
        updateData['profileImage'] = imageUrl;
        updateData['photoURL'] = imageUrl;
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .set(updateData, SetOptions(merge: true));
      
      print("✅ Updated 'users' collection");

      try {
        final docSnapshot = await FirebaseFirestore.instance
            .collection('signupuser')
            .doc(widget.uid)
            .get();
        
        if (docSnapshot.exists) {
          await FirebaseFirestore.instance
              .collection('signupuser')
              .doc(widget.uid)
              .set(updateData, SetOptions(merge: true));
          print("✅ Updated 'signupuser' collection");
        }
      } catch (e) {
        print("⚠️ 'signupuser' collection update failed: $e");
      }

      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await user.updateDisplayName(name);
        print("✅ Updated Firebase Auth display name");
      }
      
      print("✅ Firestore updated successfully");
      
    } catch (e) {
      print("❌ Error updating Firestore: $e");
      throw Exception("Failed to update profile: ${e.toString()}");
    }
  }

  bool _isValidEmail(String email) {
    final RegExp emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  /// Show email verification dialog
  void _showEmailVerificationDialog(String newEmail) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: popintext(
            text: 'Verify Your Email',
            fontSize: 20,
            color: AppColors.black,
            fw: FontWeight.w600,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              inter(
                text: 'A verification email has been sent to:',
                fontSize: 14,
                color: AppColors.grey,
                fw: FontWeight.w400,
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.blueascent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: popintext(
                  text: newEmail,
                  fontSize: 16,
                  color: AppColors.blueascent,
                  fw: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              inter(
                text: 'Please check your email and click the verification link to confirm your new email address.',
                fontSize: 14,
                color: AppColors.grey,
                fw: FontWeight.w400,
              ),
              const SizedBox(height: 8),
              inter(
                text: 'Your profile will be updated after verification.',
                fontSize: 13,
                color: Colors.green,
                fw: FontWeight.w500,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context, true);
              },
              style: TextButton.styleFrom(
                backgroundColor: AppColors.blueascent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'OK, I\'ll Verify',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<String?> _uploadImageToStorage(File image) async {
    // Implement Firebase Storage upload here
    return null;
  }

  /// Main method to save profile changes
  Future<void> saveProfile() async {
    // ✅ Declare emailChanged at the top level of this method
    bool emailChanged = false;
    
    try {
      setState(() => isLoading = true);

      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception("No user logged in");
      }

      // Get form values
      final String newEmail = emailController.text.trim();
      final String newPassword = newPasswordController.text.trim();
      final String newName = nameController.text.trim();
      final String newPhone = phoneController.text.trim();

      // Validate name
      if (newName.isEmpty) {
        throw Exception("Name cannot be empty");
      }

      // Check what fields have changed
      emailChanged = newEmail.isNotEmpty && newEmail != widget.email;
      final bool passwordChanged = newPassword.isNotEmpty;
      final bool nameChanged = newName != widget.name;
      final bool phoneChanged = newPhone != widget.phoneNumber;
      final bool imageChanged = _selectedImage != null;

      print("=== Profile Update Summary ===");
      print("Email changed: $emailChanged");
      print("Password changed: $passwordChanged");
      print("Name changed: $nameChanged");
      print("Phone changed: $phoneChanged");
      print("Image changed: $imageChanged");

      // If nothing changed
      if (!emailChanged && !passwordChanged && !nameChanged && !phoneChanged && !imageChanged) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No changes to save'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        setState(() => isLoading = false);
        return;
      }

      // If email or password changed, re-authenticate
      if (emailChanged || passwordChanged) {
        await _reAuthenticate();
      }

      // Upload image if changed
      String? uploadedImageUrl;
      if (imageChanged && _selectedImage != null) {
        uploadedImageUrl = await _uploadImageToStorage(_selectedImage!);
      }

      // STEP 1: Update email in Firebase Auth if changed
      if (emailChanged) {
        await _updateEmailInAuth(newEmail);
        // Keep old email in Firestore until verified
        await _updateFirestore(
          name: newName,
          email: widget.email, // Keep old email
          phoneNumber: newPhone,
          imageUrl: uploadedImageUrl ?? _profileImageUrl,
        );
        
        // Show verification dialog
        if (mounted) {
          _showEmailVerificationDialog(newEmail);
        }
        setState(() => isLoading = false);
        return;
      }

      // STEP 2: Update password in Firebase Auth if changed
      if (passwordChanged) {
        await _updatePasswordInAuth(newPassword);
      }

      // STEP 3: Update Firestore (when email not changed)
      await _updateFirestore(
        name: newName,
        email: newEmail,
        phoneNumber: newPhone,
        imageUrl: uploadedImageUrl ?? _profileImageUrl,
      );

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully!'),
            backgroundColor: AppColors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }

      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) {
        Navigator.pop(context, true);
      }

    } on FirebaseAuthException catch (e) {
      String errorMessage = "Authentication error";
      
      print("❌ Firebase Auth Exception: ${e.code} - ${e.message}");
      
      switch (e.code) {
        case 'requires-recent-login':
          errorMessage = "Please enter your current password to save changes";
          break;
        case 'wrong-password':
          errorMessage = "Current password is incorrect";
          break;
        case 'email-already-in-use':
          errorMessage = "This email is already used by another account";
          break;
        case 'invalid-email':
          errorMessage = "Please enter a valid email address";
          break;
        case 'weak-password':
          errorMessage = "Password must be at least 6 characters";
          break;
        case 'user-not-found':
          errorMessage = "User account not found";
          break;
        case 'too-many-requests':
          errorMessage = "Too many attempts. Please try again later";
          break;
        case 'network-request-failed':
          errorMessage = "Network error. Please check your connection";
          break;
        default:
          errorMessage = e.message ?? "Authentication error";
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
      
    } catch (e) {
      print("❌ Save profile error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      // ✅ Now emailChanged is accessible here
      if (mounted && !emailChanged) {
        setState(() => isLoading = false);
      }
    }
  }

  Widget _buildProfileImage() {
    return Center(
      child: GestureDetector(
        onTap: _pickImage,
        child: Stack(
          children: [
            CircleAvatar(
              radius: 60,
              backgroundColor: Colors.grey[200],
              child: _selectedImage != null
                  ? ClipOval(
                      child: Image.file(
                        _selectedImage!,
                        width: 120,
                        height: 120,
                        fit: BoxFit.cover,
                      ),
                    )
                  : _profileImageUrl != null && _profileImageUrl!.isNotEmpty && _profileImageUrl!.startsWith('http')
                      ? ClipOval(
                          child: Image.network(
                            _profileImageUrl!,
                            width: 120,
                            height: 120,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return ClipOval(
                                child: Image.asset(
                                  'assets/guider.png',
                                  width: 120,
                                  height: 120,
                                  fit: BoxFit.cover,
                                ),
                              );
                            },
                          ),
                        )
                      : ClipOval(
                          child: Image.asset(
                            'assets/guider.png',
                            width: 120,
                            height: 120,
                            fit: BoxFit.cover,
                          ),
                        ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(8),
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
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController controller, {
    bool obscure = false,
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          popintext(
            text: label,
            fontSize: 14,
            color: Colors.grey[600],
            fw: FontWeight.w500,
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            obscureText: obscure,
            enabled: enabled,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: enabled ? Colors.white : Colors.grey[50],
              hintText: hint,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: popintext(
          text: 'Edit Profile',
          fontSize: 18,
          color: Colors.black,
          fw: FontWeight.w600,
        ),
        actions: [
          TextButton(
            onPressed: isLoading ? null : saveProfile,
            child: inter(
              text: 'Save',
              fontSize: 16,
              color: isLoading ? AppColors.grey : AppColors.blueascent,
              fw: FontWeight.w600,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfileImage(),
                const SizedBox(height: 8),
                Center(
                  child: inter(
                    text: 'Tap to change profile photo',
                    fontSize: 12,
                    color: AppColors.grey,
                    fw: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 24),

                popintext(
                  text: 'Personal Information',
                  fontSize: 18,
                  color: AppColors.black,
                  fw: FontWeight.w600,
                ),
                const SizedBox(height: 16),

                _buildField('Full Name', nameController),
                _buildField(
                  'Email',
                  emailController,
                  enabled: true,
                  hint: 'Enter new email address',
                ),
                _buildField(
                  'Phone Number',
                  phoneController,
                  keyboardType: TextInputType.phone,
                ),
                
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.orange[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: inter(
                          text: 'Enter current password to change email or password',
                          fontSize: 12,
                          color: Colors.grey,
                          fw: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                popintext(
                  text: 'Security',
                  fontSize: 18,
                  color: AppColors.black,
                  fw: FontWeight.w600,
                ),
                const SizedBox(height: 16),
                
                _buildField(
                  'Current Password',
                  currentPasswordController,
                  obscure: true,
                  hint: 'Required to change email or password',
                ),
                _buildField(
                  'New Password',
                  newPasswordController,
                  obscure: true,
                  hint: 'Leave blank to keep current password',
                ),
                
                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.blueascent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: isLoading ? null : saveProfile,
                    child: isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Save Changes',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
          if (isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}