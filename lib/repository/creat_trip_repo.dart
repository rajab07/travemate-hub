// // import 'dart:developer';

// // import 'package:cloud_firestore/cloud_firestore.dart';
// // import 'package:firebase_auth/firebase_auth.dart';
// // import 'package:turist_app/model/trip_model.dart';

// // class CreatTripRepo {
// //   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
// //   final FirebaseAuth _auth = FirebaseAuth.instance;

// //   Future<void> createTrip(Map<String, dynamic> tripData, String tripId) async {
// //     final user = _auth.currentUser;

// //     if (user == null) {
// //       throw Exception("User not logged in");
// //     }
// //     final data = await _firestore.collection('signupuser').doc(user.uid).get();
// //     final userData = data.data();
// //     await _firestore.collection("creattripuser").doc(tripId).set({
// //       ...tripData,
// //       'userId': user.uid,
// //       'username': userData?['name'] ?? '',
// //       'createdAt': FieldValue.serverTimestamp(),
// //     });
// //   }

// //   Future<List<Trip?>> activeTripsGet() async {
// //     final data = await _firestore.collection("creattripuser").get();

// //     return data.docs.map((doc) {
// //       final json = doc.data();
// //       log("our data is $json");
// //       return Trip.fromJson(json);
// //     }).toList();
// //   }
// // }

import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:turist_app/model/trip_model.dart';

class CreatTripRepo {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Create a new trip
  Future<void> createTrip(Map<String, dynamic> tripData, String tripId) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception("User not logged in");
    }

    final data = await _firestore.collection('signupuser').doc(user.uid).get();
    final userData = data.data();

    await _firestore.collection("created_trip_by_guide").doc(tripId).set({
      ...tripData,
      'userId': user.uid,
      'username': userData?['name'] ?? '',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Get all trips
  Future<List<Trip>> activeTripsGet() async {
    try {
      final snapshot = await _firestore
          .collection("created_trip_by_guide")
          .get();

      log("📊 Guide trips found: ${snapshot.docs.length}");

      final trips = <Trip>[];
      
      for (var doc in snapshot.docs) {
        final json = doc.data();
        log("Trip data: $json");
        try {
          final trip = Trip.fromJson(json, docId: doc.id);
          trips.add(trip);
          
          if (trip.tripImageBase64 != null && trip.tripImageBase64!.isNotEmpty) {
            log("✅ Trip ${trip.location} has image");
          } else {
            log("⚠️ Trip ${trip.location} has NO image");
          }
        } catch (e) {
          log("Error parsing trip: $e");
        }
      }

      log("✅ Successfully parsed ${trips.length} guide trips");
      return trips;
    } catch (e) {
      log("❌ Error fetching guide trips: $e");
      return [];
    }
  }

  /// Delete a trip
  Future<void> deleteTrip(String tripId) async {
    await _firestore.collection("created_trip_by_guide").doc(tripId).delete();
  }
}