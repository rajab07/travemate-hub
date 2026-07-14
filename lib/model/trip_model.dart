import 'package:cloud_firestore/cloud_firestore.dart';

class Trip {
  // Core fields
  final String? docId; // Firestore document ID
  final String tripId;
  final String userId;
  final String username;
  final String location;
  final String category;
  final String transport;
  final String accommodation;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime createdAt;
  final int members;
  final bool withFamily;
  final bool withFriends;
  final String description;
  final String? tripImageBase64; // ✅ Added: Base64 image string

  // Expenses
  final int budgetEstimate;
  final int totalSpendExpense;
  final int perPersonExpense;
  final int hotelExpense;
  final int transportationExpense;
  final int dinnerExpense;

  Trip({
    this.docId,
    required this.tripId,
    required this.userId,
    required this.username,
    required this.location,
    required this.category,
    required this.transport,
    required this.accommodation,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
    required this.members,
    required this.withFamily,
    required this.withFriends,
    required this.description,
    this.tripImageBase64, // ✅ Added
    required this.budgetEstimate,
    required this.totalSpendExpense,
    required this.perPersonExpense,
    required this.hotelExpense,
    required this.transportationExpense,
    required this.dinnerExpense,
  });

  // Getter for creatorId (for edit/delete checks)
  String get creatorId => userId;

  // Helper Functions
  static int parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static DateTime parseTimestamp(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    return DateTime.now();
  }

  static bool parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    return false;
  }

  // ✅ From Firestore snapshot with document ID
  factory Trip.fromSnapshot(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Trip(
      docId: doc.id,
      tripId: data['tripId'] ?? doc.id,
      userId: data['userId'] ?? '',
      username: data['username'] ?? '',
      location: data['location'] ?? '',
      category: data['category'] ?? '',
      transport: data['transport'] ?? '',
      accommodation: data['accommodation'] ?? '',
      startDate: parseTimestamp(data['startDate']),
      endDate: parseTimestamp(data['endDate']),
      createdAt: parseTimestamp(data['createdAt']),
      members: parseInt(data['members']),
      withFamily: parseBool(data['withFamily']),
      withFriends: parseBool(data['withFriends']),
      description: data['description'] ?? '',
      tripImageBase64: data['trip_image'] ?? '', // ✅ Load image from Firestore
      budgetEstimate: parseInt(data['budgetEstimate'] ?? data['budgeteastimatr']),
      totalSpendExpense: parseInt(data['totalSpendExpense'] ?? data['total spend expence']),
      perPersonExpense: parseInt(data['perPersonExpense'] ?? data['perperson expence']),
      hotelExpense: parseInt(data['hotelExpense'] ?? data['hotel expence']),
      transportationExpense: parseInt(data['transportationExpense'] ?? data['transportation']),
      dinnerExpense: parseInt(data['dinnerExpense'] ?? data['dinner expence']),
    );
  }

  // ✅ From JSON (for other use cases)
  factory Trip.fromJson(Map<String, dynamic> json, {required String docId}) {
    return Trip(
      docId: docId,
      tripId: docId,
      userId: json['userId']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      transport: json['transport']?.toString() ?? '',
      accommodation: json['accommodation']?.toString() ?? '',
      startDate: parseTimestamp(json['startDate']),
      endDate: parseTimestamp(json['endDate']),
      createdAt: parseTimestamp(json['createdAt']),
      members: parseInt(json['members'] ?? json['member']),
      withFamily: parseBool(json['withFamily']),
      withFriends: parseBool(json['withFriends']),
      description: json['description']?.toString() ?? '',
      tripImageBase64: json['trip_image'] ?? '', // ✅ Load image from Firestore
      budgetEstimate: parseInt(json['budgetEstimate'] ?? json['budgeteastimatr']),
      totalSpendExpense: parseInt(json['totalSpendExpense'] ?? json['total spend expence']),
      perPersonExpense: parseInt(json['perPersonExpense'] ?? json['perperson expence']),
      hotelExpense: parseInt(json['hotelExpense'] ?? json['hotel expence']),
      transportationExpense: parseInt(json['transportationExpense'] ?? json['transportation']),
      dinnerExpense: parseInt(json['dinnerExpense'] ?? json['dinner expence']),
    );
  }

  // ✅ To JSON (for saving to Firestore)
  Map<String, dynamic> toJson() => {
    'tripId': tripId,
    'userId': userId,
    'username': username,
    'location': location,
    'category': category,
    'transport': transport,
    'accommodation': accommodation,
    'startDate': Timestamp.fromDate(startDate),
    'endDate': Timestamp.fromDate(endDate),
    'createdAt': Timestamp.fromDate(createdAt),
    'members': members,
    'withFamily': withFamily,
    'withFriends': withFriends,
    'description': description,
    'trip_image': tripImageBase64 ?? '', // ✅ Save image to Firestore
    'budgetEstimate': budgetEstimate,
    'totalSpendExpense': totalSpendExpense,
    'perPersonExpense': perPersonExpense,
    'hotelExpense': hotelExpense,
    'transportationExpense': transportationExpense,
    'dinnerExpense': dinnerExpense,
  };

  // ✅ Copy with method for updating
  Trip copyWith({
    String? docId,
    String? tripId,
    String? userId,
    String? username,
    String? location,
    String? category,
    String? transport,
    String? accommodation,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? createdAt,
    int? members,
    bool? withFamily,
    bool? withFriends,
    String? description,
    String? tripImageBase64,
    int? budgetEstimate,
    int? totalSpendExpense,
    int? perPersonExpense,
    int? hotelExpense,
    int? transportationExpense,
    int? dinnerExpense,
  }) {
    return Trip(
      docId: docId ?? this.docId,
      tripId: tripId ?? this.tripId,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      location: location ?? this.location,
      category: category ?? this.category,
      transport: transport ?? this.transport,
      accommodation: accommodation ?? this.accommodation,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      createdAt: createdAt ?? this.createdAt,
      members: members ?? this.members,
      withFamily: withFamily ?? this.withFamily,
      withFriends: withFriends ?? this.withFriends,
      description: description ?? this.description,
      tripImageBase64: tripImageBase64 ?? this.tripImageBase64,
      budgetEstimate: budgetEstimate ?? this.budgetEstimate,
      totalSpendExpense: totalSpendExpense ?? this.totalSpendExpense,
      perPersonExpense: perPersonExpense ?? this.perPersonExpense,
      hotelExpense: hotelExpense ?? this.hotelExpense,
      transportationExpense: transportationExpense ?? this.transportationExpense,
      dinnerExpense: dinnerExpense ?? this.dinnerExpense,
    );
  }
}