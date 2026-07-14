import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  final List<String> privacyPoints = const [
    "Your personal information is collected only to provide and improve Travel Mate Hub services.",
    "We may collect your name, email address, profile photo, and trip-related information.",
    "Your location is accessed only with your permission to provide weather updates and location-based features.",
    "Your data is stored securely using trusted cloud services such as Firebase.",
    "We do not sell, rent, or share your personal information with third parties for marketing purposes.",
    "You can update or delete your account information at any time.",
    "You can revoke location and other app permissions through your device settings.",
    "We continuously work to protect your information using industry-standard security practices.",
    "This Privacy Policy may be updated from time to time. Any changes will be reflected in the app.",
    "By using Travel Mate Hub, you agree to this Privacy Policy.",
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Privacy Policy"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Travel Mate Hub values your privacy. Please read the following points carefully:",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 20),

            Expanded(
              child: ListView.builder(
                itemCount: privacyPoints.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.privacy_tip,
                          color: Colors.blue,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            privacyPoints[index],
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            const Divider(),

            const Center(
              child: Text(
                "© 2026 Travel Mate Hub",
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}