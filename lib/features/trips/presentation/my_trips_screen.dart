import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../flight/models/flight_booking.dart';
import '../../hotel/models/hotel_booking.dart';

final myBookingsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final client = ApiClient();
  try {
    final res = await client.dio.get(ApiEndpoints.myBookings);
    if (res.statusCode == 200 && res.data['success'] == true) {
      return Map<String, dynamic>.from(res.data['data']);
    }
  } catch (_) {}
  return {'flight_bookings': [], 'hotel_bookings': []};
});

class MyTripsScreen extends ConsumerWidget {
  const MyTripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripsAsync = ref.watch(myBookingsProvider);
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Trips & Bookings'),
          bottom: const TabBar(
            indicatorColor: AppColors.secondary,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(icon: Icon(Icons.flight), text: 'Flight Tickets'),
              Tab(icon: Icon(Icons.hotel), text: 'Hotel Vouchers'),
            ],
          ),
        ),
        body: tripsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error loading trips: $e')),
          data: (data) {
            final rawFlights = (data['flight_bookings'] as List?) ?? [];
            final rawHotels = (data['hotel_bookings'] as List?) ?? [];

            final flights = rawFlights.map((f) => FlightBooking.fromJson(Map<String, dynamic>.from(f))).toList();
            final hotels = rawHotels.map((h) => HotelBooking.fromJson(Map<String, dynamic>.from(h))).toList();

            return TabBarView(
              children: [
                // 1. Flights
                flights.isEmpty
                    ? const Center(child: Text('No flight bookings found.', style: TextStyle(color: AppColors.textSecondary)))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: flights.length,
                        itemBuilder: (context, index) {
                          final f = flights[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: const Icon(Icons.flight_takeoff, color: AppColors.primary),
                              title: Text('PNR: ${f.pnr} (${f.status})', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Ref: ${f.bookingRef} • ${currency.format(f.totalAmount)}'),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: AppColors.success.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                                child: Text(f.status, style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 11)),
                              ),
                            ),
                          );
                        },
                      ),

                // 2. Hotels
                hotels.isEmpty
                    ? const Center(child: Text('No hotel bookings found.', style: TextStyle(color: AppColors.textSecondary)))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: hotels.length,
                        itemBuilder: (context, index) {
                          final h = hotels[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: const Icon(Icons.hotel, color: AppColors.secondary),
                              title: Text(h.hotelName, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Conf: ${h.confirmationNumber} • ${h.checkin}'),
                              trailing: Text(currency.format(h.totalAmount), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                            ),
                          );
                        },
                      ),
              ],
            );
          },
        ),
      ),
    );
  }
}
