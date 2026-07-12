import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:turist_app/components/inter_text.dart';
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/utils/app_colors.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Current user data
  String? currentUserId;
  String? currentUserRole;
  String? currentUserName;
  String? currentUserPhone;

  // Default WhatsApp number
  final String defaultWhatsAppNumber = '923116319668';

  // Cache for user details
  final Map<String, Map<String, dynamic>> _userCache = {};

  // Cache for notifications
  List<QueryDocumentSnapshot>? _cachedNotifications;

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
            currentUserRole = data['role'] ?? 'traveller';
            currentUserName = data['name'] ?? data['username'] ?? 'User';
            currentUserPhone = data['phone'] ?? '';
          });
        }
      }
    } catch (e) {
      print('Error getting user data: $e');
    }
  }

  /// Get username from Firestore
  Future<String> _getUsername(String userId) async {
    if (userId.isEmpty) return 'User';
    
    try {
      // Check cache first
      if (_userCache.containsKey(userId)) {
        final cachedData = _userCache[userId]!;
        return cachedData['name'] ?? cachedData['username'] ?? 'User';
      }

      // Fetch from Firestore
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      
      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        _userCache[userId] = data;
        return data['name'] ?? data['username'] ?? 'User';
      }
      return 'User';
    } catch (e) {
      print('Error getting username: $e');
      return 'User';
    }
  }

  /// Listen for real-time updates
  Stream<QuerySnapshot> _getNotificationStream() {
    if (currentUserId == null) {
      return Stream.empty();
    }

    return _firestore
        .collection('notifications')
        .where('receiverId', isEqualTo: currentUserId)
        .snapshots();
  }

  /// Accept join request
  Future<void> _acceptRequest({
    required String docId,
    required String senderId,
    required String senderName,
    required String senderPhone,
    required String senderRole,
    required String tripId,
    required String receiverId,
    required String receiverRole,
  }) async {
    try {
      await _firestore
          .collection('notifications')
          .doc(docId)
          .update({
            'status': 'accepted',
            'updatedAt': FieldValue.serverTimestamp(),
          });

      String acceptanceMessage;
      if (senderRole == 'guide' && receiverRole == 'traveller') {
        acceptanceMessage = 'A guide has accepted your request to join the trip! 🎉';
      } else {
        acceptanceMessage = 'Your request to join the trip has been accepted! 🎉';
      }

      await _firestore.collection('notifications').add({
        'type': 'request_accepted',
        'senderId': receiverId,
        'senderName': currentUserName ?? 'User',
        'senderPhone': currentUserPhone ?? '',
        'senderRole': receiverRole,
        'receiverId': senderId,
        'receiverName': senderName,
        'receiverRole': senderRole,
        'tripId': tripId,
        'message': acceptanceMessage,
        'status': 'read',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _showWhatsAppDialog(
        userName: senderName,
        userPhone: senderPhone,
        userRole: senderRole,
      );
    } catch (e) {
      print('Error accepting request: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error accepting request: $e'),
          backgroundColor: AppColors.red,
        ),
      );
    }
  }

  /// Decline join request
  Future<void> _declineRequest({
    required String docId,
    required String senderId,
    required String senderName,
    required String tripId,
    required String receiverId,
    required String receiverName,
  }) async {
    try {
      await _firestore
          .collection('notifications')
          .doc(docId)
          .update({
            'status': 'declined',
            'updatedAt': FieldValue.serverTimestamp(),
          });

      await _firestore.collection('notifications').add({
        'type': 'request_declined',
        'senderId': receiverId,
        'senderName': receiverName,
        'senderPhone': currentUserPhone ?? '',
        'senderRole': currentUserRole ?? 'traveller',
        'receiverId': senderId,
        'receiverName': senderName,
        'receiverRole': 'traveller',
        'tripId': tripId,
        'message': 'Your request to join the trip has been declined.',
        'status': 'read',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Request declined'),
          backgroundColor: AppColors.red,
        ),
      );
    } catch (e) {
      print('Error declining request: $e');
    }
  }

  /// Open WhatsApp
  void _openWhatsApp({required String phoneNumber, required String userName}) async {
    String cleanedNumber = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (cleanedNumber.isEmpty) {
      cleanedNumber = defaultWhatsAppNumber;
    }
    
    if (!cleanedNumber.startsWith('92') && !cleanedNumber.startsWith('+')) {
      cleanedNumber = '92$cleanedNumber';
    }
    
    cleanedNumber = cleanedNumber.replaceAll('+', '');
    
    final String message = 'Hello! I have accepted your request to join the trip. Let\'s connect! 😊';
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

  /// Show WhatsApp dialog
  void _showWhatsAppDialog({
    required String userName,
    required String userPhone,
    required String userRole,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: popintext(
            text: 'Connect on WhatsApp?',
            fontSize: 18,
            color: AppColors.black,
            fw: FontWeight.w600,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              inter(
                text: 'Do you want to connect with $userName on WhatsApp?',
                fontSize: 14,
                color: AppColors.grey,
                fw: FontWeight.w400,
              ),
              const SizedBox(height: 8),
              inter(
                text: 'This will open WhatsApp chat with them.',
                fontSize: 12,
                color: AppColors.grey,
                fw: FontWeight.w400,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Request accepted!'),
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
                _openWhatsApp(
                  phoneNumber: userPhone,
                  userName: userName,
                );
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

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        titleSpacing: screenWidth * 0.2,
        title: popintext(
          text: 'Notifications',
          fontSize: 16,
          color: AppColors.black,
          fw: FontWeight.w600,
        ),
        actions: const [Icon(Icons.more_vert_outlined)],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: screenHeight * 0.022),
            Center(
              child: inter(
                text: 'Today',
                fontSize: 16,
                color: AppColors.grey,
                fw: FontWeight.w600,
              ),
            ),
            SizedBox(height: screenHeight * 0.02),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _getNotificationStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting && 
                      _cachedNotifications == null) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            '⚠️ Error loading notifications',
                            style: TextStyle(fontSize: 18, color: Colors.red),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            snapshot.error.toString(),
                            style: const TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _cachedNotifications = null;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.blueascent,
                            ),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }

                  List<QueryDocumentSnapshot> notifications;
                  if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                    notifications = snapshot.data!.docs;
                    _cachedNotifications = notifications;
                  } else if (_cachedNotifications != null && _cachedNotifications!.isNotEmpty) {
                    notifications = _cachedNotifications!;
                  } else {
                    return const Center(
                      child: Text(
                        'No notifications',
                        style: TextStyle(fontSize: 14, color: Colors.grey),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final notification = notifications[index];
                      final data = notification.data() as Map<String, dynamic>;
                      
                      String notificationId = notification.id;
                      String type = data['type'] ?? 'join_request';
                      String senderId = data['senderId'] ?? '';
                      String senderName = data['senderName'] ?? 'Unknown User';
                      String senderPhone = data['senderPhone'] ?? '';
                      String senderRole = data['senderRole'] ?? 'traveller';
                      String receiverRole = data['receiverRole'] ?? 'guide';
                      String tripId = data['tripId'] ?? '';
                      String message = data['message'] ?? '';
                      String status = data['status'] ?? 'pending';
                      String tripLocation = data['tripLocation'] ?? '';
                      String receiverName = data['receiverName'] ?? 'User';

                      bool isPending = status == 'pending';
                      bool isJoinRequest = type == 'join_request' || type == 'guide_join_request';
                      bool isAccepted = type == 'request_accepted';
                      bool isDeclined = type == 'request_declined';

                      if (isPending && isJoinRequest) {
                        return _buildJoinRequestNotification(
                          notificationId: notificationId,
                          senderId: senderId,
                          senderName: senderName,
                          senderPhone: senderPhone,
                          senderRole: senderRole,
                          receiverRole: receiverRole,
                          tripId: tripId,
                          message: message,
                          tripLocation: tripLocation,
                          receiverName: receiverName,
                        );
                      } else if (isAccepted) {
                        return _buildRequestAcceptedNotification(
                          senderId: senderId,
                          senderName: senderName,
                          message: message,
                        );
                      } else if (isDeclined) {
                        return _buildRequestDeclinedNotification(
                          senderName: senderName,
                          message: message,
                        );
                      } else if (status == 'accepted' || status == 'declined') {
                        return _buildStatusNotification(
                          senderName: senderName,
                          message: message,
                          status: status,
                        );
                      } else {
                        return _buildGenericNotification(
                          senderName: senderName,
                          message: message,
                        );
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build join request notification
  Widget _buildJoinRequestNotification({
    required String notificationId,
    required String senderName,
    required String senderPhone,
    required String senderId,
    required String senderRole,
    required String receiverRole,
    required String tripId,
    required String message,
    required String tripLocation,
    required String receiverName,
  }) {
    return FutureBuilder<String>(
      future: _getUsername(senderId),
      builder: (context, snapshot) {
        final displayName = snapshot.data ?? senderName;
        
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                spreadRadius: 1,
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile avatar
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.blueascent.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.blueascent,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Content - Using Expanded with Column for full text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Username - Full display, no truncation
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Message - Full text, wraps to next line
                    Text(
                      message.isNotEmpty ? message : 'Wants to join your trip',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: Colors.grey,
                      ),
                    ),
                    if (tripLocation.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '📍 $tripLocation',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.blueascent,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    // Buttons
                    Row(
                      children: [
                        // Decline button
                        SizedBox(
                          height: 36,
                          child: TextButton(
                            onPressed: () => _declineRequest(
                              docId: notificationId,
                              senderId: senderId,
                              senderName: displayName,
                              tripId: tripId,
                              receiverId: currentUserId ?? '',
                              receiverName: currentUserName ?? 'User',
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              backgroundColor: AppColors.red,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Decline',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Accept button
                        SizedBox(
                          height: 36,
                          child: TextButton(
                            onPressed: () => _acceptRequest(
                              docId: notificationId,
                              senderId: senderId,
                              senderName: displayName,
                              senderPhone: senderPhone,
                              senderRole: senderRole,
                              tripId: tripId,
                              receiverId: currentUserId ?? '',
                              receiverRole: receiverRole,
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              backgroundColor: AppColors.green,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Accept',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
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
    );
  }

  /// Build request accepted notification
  Widget _buildRequestAcceptedNotification({
    required String senderId,
    required String senderName,
    required String message,
  }) {
    return FutureBuilder<String>(
      future: _getUsername(senderId),
      builder: (context, snapshot) {
        final displayName = snapshot.data ?? senderName;
        
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                spreadRadius: 1,
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 30,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message.isNotEmpty ? message : 'Your request has been accepted! 🎉',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: Colors.green,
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
  }

  /// Build request declined notification
  Widget _buildRequestDeclinedNotification({
    required String senderName,
    required String message,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.cancel,
                color: Colors.red,
                size: 30,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  senderName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message.isNotEmpty ? message : 'Your request has been declined.',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build status notification
  Widget _buildStatusNotification({
    required String senderName,
    required String message,
    required String status,
  }) {
    Color statusColor = status == 'accepted' ? AppColors.green : AppColors.red;
    String statusText = status == 'accepted' ? '✅ Accepted' : '❌ Declined';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                status == 'accepted' ? Icons.check_circle : Icons.cancel,
                color: statusColor,
                size: 30,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  senderName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build generic notification
  Widget _buildGenericNotification({
    required String senderName,
    required String message,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                senderName.isNotEmpty ? senderName[0].toUpperCase() : 'U',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  senderName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Colors.grey,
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