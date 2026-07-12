import 'package:flutter/material.dart';
import 'package:turist_app/components/inter_text.dart';
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/model/forecastweather_model.dart';
import 'package:turist_app/model/currentweather_model.dart';
// whatsapp helper is implemented locally in this file
import 'package:turist_app/repository/creat_trip_repo.dart';
import 'package:turist_app/services/weather_api.dart';
import 'package:turist_app/utils/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  Future<void> _launchWhatsapp({required String number, required String message}) async {
    final Uri whatsappUri = Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(whatsappUri)) {
      await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('WhatsApp not installed')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // screen size values available if needed
    // final screenWidth = MediaQuery.of(context).size.width;
    // final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: popintext(text: 'Weather & 7-Day Forecast', fontSize: 16, color: AppColors.black, fw: FontWeight.w600),
        actions: const [Icon(Icons.more_vert_outlined)],
      ),
      body: SingleChildScrollView(
        child: FutureBuilder<List<dynamic>>(
          // using dynamic because your repo returns trip objects; adapt if needed
          future: CreatTripRepo().activeTripsGet(),
          builder: (context, tripSnap) {
            if (tripSnap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            if (tripSnap.hasError) return Center(child: Text('Error: \\${tripSnap.error}'));
            final trips = tripSnap.data ?? [];
            if (trips.isEmpty) return const Center(child: Text('No active trips found'));

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: trips.length,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              itemBuilder: (context, index) {
                final trip = trips[index];

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Trip header image
                    Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      clipBehavior: Clip.hardEdge,
                      child: Stack(
                        children: [
                          Image.asset(
                            'assets/swizerland.png',
                            width: double.infinity,
                            height: 200,
                            fit: BoxFit.cover,
                          ),
                          Positioned(
                            left: 16,
                            top: 16,
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.asset('assets/maria.png', width: 40, height: 40, fit: BoxFit.cover),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    inter(text: 'Planned by', fontSize: 12, color: AppColors.white, fw: FontWeight.w400),
                                    inter(text: trip.username.toString(), fontSize: 12, color: AppColors.white, fw: FontWeight.w600),
                                  ],
                                )
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Location + small current temp
                    ListTile(
                      leading: const Icon(Icons.location_on_outlined),
                      title: popintext(text: trip.location.toString(), fontSize: 16, color: AppColors.black, fw: FontWeight.w600),
                      trailing: FutureBuilder<CurrentWeatherModel>(
                        future: WeatherApi.getCurrentWeather(),
                        builder: (context, snap) {
                          if (snap.hasData) {
                            final w = snap.data!;
                            return Row(mainAxisSize: MainAxisSize.min, children: [
                              inter(text: '${w.temperature.toStringAsFixed(0)}°', fontSize: 14, color: AppColors.grey, fw: FontWeight.w400),
                              const SizedBox(width: 8),
                              Image.network(w.icon, width: 24, height: 24, errorBuilder: (c, e, s) => Icon(Icons.wb_cloudy_outlined, color: AppColors.grey)),
                            ]);
                          }
                          return Icon(Icons.wb_cloudy_outlined, color: AppColors.grey);
                        },
                      ),
                    ),

                    // Dates & members
                    ListTile(leading: const Icon(Icons.calendar_month_outlined), title: inter(text: '${trip.startDate.day} to ${trip.endDate.day}-${trip.endDate.month}-${trip.endDate.year}', fontSize: 14, color: AppColors.grey, fw: FontWeight.w400)),
                    ListTile(leading: const Icon(Icons.person_3_outlined), title: Row(children: [popintext(text: trip.members.toString(), fontSize: 14, color: AppColors.grey, fw: FontWeight.w400, maxLines: 1), inter(text: ' Member(s)', fontSize: 14, color: AppColors.grey, fw: FontWeight.w400)])),

                    const SizedBox(height: 12),

                    // Current weather card and forecast
                    FutureBuilder<CurrentWeatherModel>(
                      future: WeatherApi.getCurrentWeather(),
                      builder: (context, curSnap) {
                        if (!curSnap.hasData) return const SizedBox.shrink();
                        final weather = curSnap.data!;

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Card(
                                elevation: 6,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 88,
                                        height: 88,
                                        decoration: BoxDecoration(color: AppColors.blueascent.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                                        child: Center(child: Image.network(weather.icon, width: 64, height: 64, errorBuilder: (c, e, s) => Icon(Icons.wb_sunny, size: 56, color: AppColors.blueascent))),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: popintext(
                                                    text: '${weather.temperature.toStringAsFixed(0)}°',
                                                    fontSize: 36,
                                                    color: AppColors.black,
                                                    fw: FontWeight.w700,
                                                    maxLines: 1,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Flexible(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      inter(text: weather.condition, fontSize: 14, color: AppColors.grey, fw: FontWeight.w500),
                                                      inter(text: weather.location, fontSize: 12, color: AppColors.grey, fw: FontWeight.w400),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            Row(
                                              children: [
                                                _smallInfo(Icons.thermostat_outlined, '${weather.feelsLike.toStringAsFixed(0)}°'),
                                                const SizedBox(width: 12),
                                                _smallInfo(Icons.water_drop, '${weather.humidity}%'),
                                                const SizedBox(width: 12),
                                                _smallInfo(Icons.air, '${weather.windKph} km/h'),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Forecast horizontal pills
                              FutureBuilder<ForecastWeatherModel>(
                                future: WeatherApi.getWeatherForecast(days: 7),
                                builder: (context, fSnap) {
                                  if (fSnap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                                  if (!fSnap.hasData) return const SizedBox.shrink();
                                  final forecast = fSnap.data!;
                                  final days = forecast.forecast;

                                  return Container(
                                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                                    decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(12)),
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Row(
                                        children: days.map((d) {
                                          final date = DateTime.parse(d.date);
                                          final dayName = _getDayName(date.weekday);
                                          return Container(
                                            width: 86,
                                            margin: const EdgeInsets.symmetric(horizontal: 6),
                                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                                              inter(text: dayName, fontSize: 12, color: AppColors.grey, fw: FontWeight.w600, textAlign: TextAlign.center),
                                              const SizedBox(height: 6),
                                              Image.network(d.icon, width: 36, height: 36, errorBuilder: (c, e, s) => Icon(Icons.cloud, color: AppColors.blueascent)),
                                              const SizedBox(height: 6),
                                              popintext(text: '${d.maxTempC.toStringAsFixed(0)}°', fontSize: 14, color: AppColors.black, fw: FontWeight.w700),
                                              inter(text: '${d.minTempC.toStringAsFixed(0)}°', fontSize: 12, color: AppColors.grey, fw: FontWeight.w400)
                                            ]),
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  );
                                },
                              ),

                              const SizedBox(height: 12),

                              // Join Trip button
                              SizedBox(
                                height: 56,
                                child: ElevatedButton.icon(
                                  onPressed: () => _launchWhatsapp(number: '923288898341', message: 'Hello! I want to join this trip 😊'),
                                  icon: const Icon(Icons.message, color: Colors.white),
                                  label: const Text('Join Trip', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.blueascent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                ),
                              ),

                              const SizedBox(height: 12),

                              ListTile(
                                onTap: () => _launchWhatsapp(number: '923288898341', message: 'Hello! I want to join the trip 😊'),
                                leading: Container(height: 60, width: 60, decoration: BoxDecoration(color: AppColors.green, shape: BoxShape.circle), child: const Icon(Icons.messenger_outline_rounded, color: AppColors.white)),
                                title: inter(text: 'Open Chat', fontSize: 16, color: AppColors.black, fw: FontWeight.w600),
                                subtitle: inter(text: 'Chat with guider or group', fontSize: 11, color: AppColors.grey, fw: FontWeight.w300),
                              ),

                              const SizedBox(height: 20),
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 24),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  String _getDayName(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[(weekday - 1) % 7];
  }

  Widget _smallInfo(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.grey),
        const SizedBox(width: 6),
        inter(text: text, fontSize: 12, color: AppColors.grey, fw: FontWeight.w400),
      ],
    );
  }
}
