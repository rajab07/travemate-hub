import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import 'package:random_string/random_string.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:turist_app/active_trip.dart';
import 'package:turist_app/classes/date_picker.dart';
import 'package:turist_app/classes/prson_count.dart';
import 'package:turist_app/components/custom_drop_down.dart';
import 'package:turist_app/components/custom_text_field.dart';
import 'package:turist_app/components/inter_text.dart';
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/repository/creat_trip_repo.dart';
import 'package:turist_app/utils/app_colors.dart';

class CreatTrip extends StatefulWidget {
  const CreatTrip({super.key});

  @override
  State<CreatTrip> createState() => _CreatTripState();
}

class _CreatTripState extends State<CreatTrip> {
  // dates
  DateTime? startDate;
  DateTime? endDate;

  // members
  int memberCount = 1;

  // image picker
  File? _image;
  final ImagePicker _picker = ImagePicker();

  // checkboxes
  bool femaleFriends = false;
  bool Public = false;

  // dropdown values (IMPORTANT)
  String? selectedCategory;
  String? selectedTransport;
  String? selectedAccommodation;

  // controllers
  final TextEditingController discriptioncontroller = TextEditingController();
  final TextEditingController destinationcontroller = TextEditingController();
  double? _destinationLat;
  double? _destinationLon;
  final TextEditingController budgetecontroller = TextEditingController();
  TextEditingController hotelbookingcontroller = TextEditingController();
  TextEditingController transportcontroller = TextEditingController();
  TextEditingController dinnercontroller = TextEditingController();
  TextEditingController totalspendcontroller = TextEditingController();
  TextEditingController perpersoncontroller = TextEditingController();

  Future<void> pickImage() async {
    final XFile? pickedImage = await _picker.pickImage(
      source: ImageSource.gallery,
    );
    if (pickedImage != null) {
      setState(() => _image = File(pickedImage.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenheight = MediaQuery.of(context).size.height;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        titleSpacing: screenWidth * 0.2,
        title: popintext(
          text: 'Create Trip',
          fontSize: 16,
          color: AppColors.black,
          fw: FontWeight.w600,
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// CHECKBOX
              Row(
                children: [
                  Transform.scale(
                    scale: 1.4,
                    child: Checkbox(
                      shape: CircleBorder(),
                      value: femaleFriends,
                      onChanged: (v) {
                        setState(() {
                          femaleFriends = v!;
                          if (v) Public = false;
                        });
                      },
                    ),
                  ),
                  inter(text: 'Public', fontSize: 14, color: AppColors.black),

                  const SizedBox(width: 20),

                  Transform.scale(
                    scale: 1.4,
                    child: Checkbox(
                      shape: CircleBorder(),

                      // checkColor: AppColors.black,
                      value: Public,
                      onChanged: (v) {
                        setState(() {
                          Public = v!;
                          if (v) femaleFriends = false;
                        });
                      },
                    ),
                  ),
                  inter(
                    text: 'Female Friends',
                    fontSize: 14,
                    color: AppColors.black,
                  ),
                ],
              ),

              SizedBox(height: screenheight * 0.04),

              /// DESTINATION (MAP)
              inter(
                text: 'Destination',
                fontSize: 14,
                color: AppColors.black,
                fw: FontWeight.w400,
              ),
              GestureDetector(
                onTap: () async {
                  // open search page and await selection
                  final result = await Navigator.push<Map<String, dynamic>?>(
                    context,
                    MaterialPageRoute(builder: (_) => const DestinationSearchPage()),
                  );

                  if (result != null) {
                    setState(() {
                      destinationcontroller.text = result['name'] ?? '';
                      _destinationLat = result['lat'] as double?;
                      _destinationLon = result['lon'] as double?;
                    });
                  }
                },
                child: AbsorbPointer(
                  child: customTextField(
                    hint: 'Where are you going?',
                    icon: Icon(Icons.location_pin),
                    readOnly: true,
                    controller: destinationcontroller,
                  ),
                ),
              ),

              SizedBox(height: screenheight * 0.04),

              /// IMAGE
              inter(
                text: 'Trip Cover',
                fontSize: 14,
                color: AppColors.black,
                fw: FontWeight.w400,
              ),

              InkWell(
                onTap: pickImage,
                child: Container(
                  height: screenheight * 0.25,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Color.fromARGB(67, 158, 158, 158),
                    ),
                    image: _image != null
                        ? DecorationImage(
                            image: FileImage(_image!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _image == null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_circle_outline_outlined,
                                color: AppColors.grey,
                              ),
                              inter(
                                text: 'Add cover photo',
                                fontSize: 16,
                                color: AppColors.grey,
                                fw: FontWeight.w400,
                              ),
                            ],
                          ),
                        )
                      : null,
                ),
              ),

              SizedBox(height: screenheight * 0.04),

              /// DATES
              inter(
                text: 'Dates',
                fontSize: 16,
                color: AppColors.black,
                fw: FontWeight.w400,
              ),
              Row(
                children: [
                  Expanded(
                    child: DatePickerField(
                      label: 'dd/mm/yy',
                      selectedDate: startDate,
                      onDateChanged: (d) => setState(() => startDate = d),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DatePickerField(
                      label: 'dd/mm/yy',
                      selectedDate: endDate,
                      onDateChanged: (d) => setState(() => endDate = d),
                    ),
                  ),
                ],
              ),

              SizedBox(height: screenheight * 0.04),

              /// DESCRIPTION (FIXED)
              inter(
                text: 'Trip Description',
                fontSize: 14,
                color: AppColors.black,
                fw: FontWeight.w400,
              ),
              Container(
                height: screenheight * 0.25,
                decoration: BoxDecoration(
                  // color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color.fromARGB(66, 0, 0, 0)),
                ),
                child: TextFormField(
                  controller: discriptioncontroller,
                  decoration: InputDecoration(
                    hintText: 'Write short description about trip',
                    hintStyle: TextStyle(color: AppColors.grey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AppColors.white, width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AppColors.white),
                    ),
                  ),
                ),
              ),

              SizedBox(height: screenheight * 0.04),

              /// MEMBERS
              inter(
                text: 'Travel Members',
                fontSize: 14,
                color: AppColors.black,
                fw: FontWeight.w400,
              ),
              MemberCounter(
                count: memberCount,
                onIncrement: () => setState(() => memberCount++),
                onDecrement: () =>
                    setState(() => memberCount > 1 ? memberCount-- : null),
              ),

              SizedBox(height: screenheight * 0.04),
              // budget astimate
              inter(
                text: 'Budget Estimated',
                fontSize: 14,
                color: AppColors.black,
                fw: FontWeight.w400,
              ),
              customTextField(
                hint: 'Budget estimated',
                controller: budgetecontroller,
                icon: Icon(
                  Icons.monetization_on_outlined,
                  color: AppColors.grey,
                ),
                readOnly: true,
                hintStyle: TextStyle(color: AppColors.grey),
              ),

              SizedBox(height: screenheight * 0.04),

              /// CATEGORY
              inter(
                text: 'Category',
                fontSize: 14,
                color: AppColors.black,
                fw: FontWeight.w400,
              ),
              customDropdownField(
                hint: 'Select trip category',
                items: const [
                  DropdownMenuItem(value: 'Friends', child: Text('Public')),
                  DropdownMenuItem(
                    value: 'Family',
                    child: Text('Female friends'),
                  ),
                  DropdownMenuItem(value: 'Group', child: Text('Group')),
                ],
                onChanged: (v) => selectedCategory = v,
              ),

              SizedBox(height: screenheight * 0.04),

              /// TRANSPORT
              inter(
                text: 'Transport',
                fontSize: 14,
                color: AppColors.black,
                fw: FontWeight.w400,
              ),

              customDropdownField(
                hint: 'Select transport',
                items: const [
                  DropdownMenuItem(value: 'Bus', child: Text('Bus')),
                  DropdownMenuItem(value: 'Car', child: Text('Car')),
                  DropdownMenuItem(value: 'Own Ride', child: Text('Own Ride')),
                ],
                onChanged: (v) => selectedTransport = v,
              ),

              SizedBox(height: screenheight * 0.04),

              /// ACCOMMODATION
              inter(
                text: 'Accommodation',
                fontSize: 14,
                color: AppColors.black,
                fw: FontWeight.w400,
              ),

              customDropdownField(
                hint: 'Select accommodation',
                items: const [
                  DropdownMenuItem(value: 'Room', child: Text('Room')),
                  DropdownMenuItem(value: 'Rooms', child: Text('Rooms')),
                  DropdownMenuItem(value: 'Building', child: Text('Building')),
                ],
                onChanged: (v) => selectedAccommodation = v,
              ),
              SizedBox(height: screenheight * 0.02),

              Container(
                // margin: EdgeInsets.symmetric(vertical: screenheight * 0.02),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),

                  // color: Colors.white,
                ),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.symmetric(horizontal: 16),
                  childrenPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  leading: Icon(
                    Icons.account_balance_wallet,
                    color: AppColors.blueascent,
                  ),
                  title: Text(
                    'Expenses Details',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.black,
                    ),
                  ),
                  trailing: Icon(Icons.keyboard_arrow_down),
                  children: [
                    // 👇👇 AAP KA CODE – NO CHANGE 👇👇
                    SizedBox(height: screenheight * 0.04),
                    customTextField(
                      hint: 'hotel booking expense',
                      controller: hotelbookingcontroller,
                      icon: Icon(Icons.hotel, color: AppColors.grey),
                      readOnly: true,
                      hintStyle: TextStyle(color: AppColors.grey),
                    ),
                    SizedBox(height: screenheight * 0.04),

                    customTextField(
                      hint: 'transportation expense',
                      controller: transportcontroller,
                      icon: Icon(Icons.directions_car, color: AppColors.grey),
                      readOnly: true,
                      hintStyle: TextStyle(color: AppColors.grey),
                    ),
                    SizedBox(height: screenheight * 0.04),

                    customTextField(
                      hint: 'dinner expense',
                      controller: dinnercontroller,
                      icon: Icon(Icons.dinner_dining, color: AppColors.grey),
                      readOnly: true,
                      hintStyle: TextStyle(color: AppColors.grey),
                    ),
                    SizedBox(height: screenheight * 0.04),

                    customTextField(
                      hint: 'Total Spend Expense',
                      controller: totalspendcontroller,
                      icon: Icon(Icons.attach_money, color: AppColors.grey),
                      readOnly: true,
                      hintStyle: TextStyle(color: AppColors.grey),
                    ),
                    SizedBox(height: screenheight * 0.04),

                    customTextField(
                      hint: 'Per Person Expense',
                      controller: perpersoncontroller,
                      icon: Icon(Icons.person, color: AppColors.grey),
                      readOnly: true,
                      hintStyle: TextStyle(color: AppColors.grey),
                    ),
                  ],
                ),
              ),

              // SizedBox(height: screenheight * 0.04),
              // customTextField(
              //   hint: 'hotel booking expence',
              //   controller: hotelbookingcontroller,
              //   icon: Icon(Icons.hotel, color: AppColors.grey),
              //   readOnly: true,
              //   hintStyle: TextStyle(color: AppColors.grey),
              // ),
              // SizedBox(height: screenheight * 0.04),

              // customTextField(
              //   hint: 'transportation expence',
              //   controller: transportcontroller,
              //   icon: Icon(Icons.hotel, color: AppColors.grey),
              //   readOnly: true,
              //   hintStyle: TextStyle(color: AppColors.grey),
              // ),
              // SizedBox(height: screenheight * 0.04),

              // customTextField(
              //   hint: 'dinner expence',
              //   controller: dinnercontroller,
              //   icon: Icon(Icons.dinner_dining, color: AppColors.grey),
              //   readOnly: true,
              //   hintStyle: TextStyle(color: AppColors.grey),
              // ),
              // SizedBox(height: screenheight * 0.04),
              // customTextField(
              //   hint: 'Total Spend Expence',
              //   controller: totalspendcontroller,
              //   icon: Icon(Icons.attach_money, color: AppColors.grey),
              //   readOnly: true,
              //   hintStyle: TextStyle(color: AppColors.grey),
              // ),
              // SizedBox(height: screenheight * 0.04),
              // customTextField(
              //   hint: 'Per Person Expence',
              //   controller: perpersoncontroller,
              //   icon: Icon(Icons.person, color: AppColors.grey),
              //   readOnly: true,
              //   hintStyle: TextStyle(color: AppColors.grey),
              // ),

              /// SAVE BUTTON (FINAL & WORKING)
              SizedBox(height: screenheight * 0.04),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ElevatedButton(
                      onPressed: () {},
                      child: inter(
                        text: 'Cancel',
                        fontSize: 16,
                        color: AppColors.black,
                        fw: FontWeight.w500,
                      ),
                    ),
                    ElevatedButton(
                      style: ButtonStyle(
                        backgroundColor: WidgetStatePropertyAll(
                          AppColors.blueascent,
                        ),
                      ),
                      onPressed: () async {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => ActiveTrip()),
                        );
                        final user = FirebaseAuth.instance.currentUser;
                        if (user == null) {
                          Fluttertoast.showToast(msg: "Please login first");
                          return;
                        }

                        String tripId = randomAlphaNumeric(10);

                        await CreatTripRepo().createTrip({
                          'tripId': tripId,
                          'userId': user.uid,
                          'withFamily': femaleFriends,
                          'withFriends': Public,
                          'description': discriptioncontroller.text,
                          'members': memberCount,
                          'category': selectedCategory,
                          'transport': selectedTransport,
                          'accommodation': selectedAccommodation,
                          'startDate': startDate,
                          'endDate': endDate,
                          'createdAt': DateTime.now(),
                          'budgeteastimatr': budgetecontroller.text,
                          'location': destinationcontroller.text,
                          'locationLat': _destinationLat,
                          'locationLon': _destinationLon,
                          'hotel expence': hotelbookingcontroller.text,
                          'transportation': transportcontroller.text,
                          'dinner expence': dinnercontroller.text,
                          'perperson expence': perpersoncontroller.text,
                          'total spend expence': totalspendcontroller.text,
                        }, tripId);

                        Fluttertoast.showToast(msg: "Trip saved successfully");
                      },
                      child: inter(
                        text: 'Save Trip',
                        fontSize: 16,
                        color: AppColors.white,
                        fw: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------- Destination search page ----------------------
class DestinationSearchPage extends StatefulWidget {
  const DestinationSearchPage({super.key});

  @override
  State<DestinationSearchPage> createState() => _DestinationSearchPageState();
}

class _DestinationSearchPageState extends State<DestinationSearchPage> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _predictions = [];
  bool _loading = false;
  String? _errorMessage;

  // Replace with your Google API key
  static const String _googleApiKey = 'AIzaSyB_8gavyfzAIRyMl4eD18iGe_s27fjBSDo';

  Future<void> _searchPlaces(String input) async {
    if (input.isEmpty) {
      setState(() => _predictions = []);
      return;
    }

    setState(() => _loading = true);
    final url = Uri.https('maps.googleapis.com', '/maps/api/place/autocomplete/json', {
      'input': input,
      'key': _googleApiKey,
      'types': 'geocode',
      'language': 'en',
    });

    try {
      final resp = await http.get(url);
      if (resp.statusCode != 200) {
        _errorMessage = 'HTTP ${resp.statusCode}: ${resp.body}';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_errorMessage!)));
        setState(() => _predictions = []);
        return;
      }

      final body = jsonDecode(resp.body);
      if (body['status'] == 'OK') {
        final preds = (body['predictions'] as List)
            .map((p) => {'description': p['description'], 'place_id': p['place_id']})
            .toList();
        setState(() {
          _predictions = List<Map<String, dynamic>>.from(preds);
          _errorMessage = null;
        });
      } else {
        _errorMessage = '${body['status']}: ${body['error_message'] ?? ''}';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_errorMessage!)));
        setState(() => _predictions = []);
      }
    } catch (e) {
      _errorMessage = 'Exception: $e';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_errorMessage!)));
      setState(() => _predictions = []);
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<Map<String, dynamic>?> _getPlaceDetails(String placeId) async {
    final url = Uri.https('maps.googleapis.com', '/maps/api/place/details/json', {
      'place_id': placeId,
      'fields': 'name,formatted_address,geometry',
      'key': _googleApiKey,
      'language': 'en',
    });

    try {
      final resp = await http.get(url);
      if (resp.statusCode != 200) {
        _errorMessage = 'HTTP ${resp.statusCode}: ${resp.body}';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_errorMessage!)));
        return null;
      }

      final body = jsonDecode(resp.body);
      if (body['status'] == 'OK') {
        final result = body['result'];
        final name = result['formatted_address'] ?? result['name'] ?? '';
        final loc = result['geometry']?['location'];
        if (loc != null) {
          final lat = (loc['lat'] as num).toDouble();
          final lon = (loc['lng'] as num).toDouble();
          return {'name': name, 'lat': lat, 'lon': lon};
        }
      } else {
        _errorMessage = '${body['status']}: ${body['error_message'] ?? ''}';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_errorMessage!)));
      }
    } catch (e) {
      _errorMessage = 'Exception: $e';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_errorMessage!)));
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search destination')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(hintText: 'Search for a place'),
              onChanged: (v) => _searchPlaces(v),
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _predictions.length,
              itemBuilder: (context, i) {
                final p = _predictions[i];
                return ListTile(
                  title: Text(p['description'] ?? ''),
                  onTap: () async {
                    final details = await _getPlaceDetails(p['place_id']!);
                    if (details != null) {
                      Navigator.pop(context, details);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to get place details')));
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

