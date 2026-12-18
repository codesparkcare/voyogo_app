import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/widgets/voyogo_header.dart';
import '../../../core/widgets/voyogo_nav_drawer.dart';
import '../providers/hotel_provider.dart';
import 'destination_picker_sheet.dart';

class HotelSearchScreen extends ConsumerStatefulWidget {
  const HotelSearchScreen({super.key});

  @override
  ConsumerState<HotelSearchScreen> createState() => _HotelSearchScreenState();
}

class _HotelSearchScreenState extends ConsumerState<HotelSearchScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _city = '';
  String? _locationId;
  DateTime _checkin = DateTime.now().add(const Duration(days: 3));
  DateTime _checkout = DateTime.now().add(const Duration(days: 7));
  int _rooms = 1;
  int _adults = 2;
  int _children = 0;

  void _pickDestination() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DestinationPickerSheet(
        onSelected: (item) {
          setState(() {
            _city = (item['fullName'] ?? item['label'] ?? item['name'] ?? item['city'] ?? '').toString();
            _locationId = (item['id'] ?? item['locationId'])?.toString();
          });
        },
      ),
    );
  }

  Future<void> _pickDates() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _checkin, end: _checkout),
    );

    if (picked != null) {
      setState(() {
        _checkin = picked.start;
        _checkout = picked.end;
      });
    }
  }

  void _onSearchHotels() {
    final checkinStr = DateFormat('yyyy-MM-dd').format(_checkin);
    final checkoutStr = DateFormat('yyyy-MM-dd').format(_checkout);

    ref.read(hotelProvider.notifier).searchHotels(
      city: _city,
      checkin: checkinStr,
      checkout: checkoutStr,
      rooms: _rooms,
      adults: _adults,
      children: _children,
      locationId: _locationId,
    );

    context.push('/hotels/results', extra: {
      'city': _city,
      'checkin': _checkin,
      'checkout': _checkout,
      'rooms': _rooms,
      'adults': _adults,
      'children': _children,
    });
  }

  @override
  Widget build(BuildContext context) {
    final nights = _checkout.difference(_checkin).inDays;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF1F5F9),
      endDrawer: const VoyogoNavDrawer(activeKey: 'hotels'),
      body: Column(
        children: [
          VoyogoHeader(
            showBackButton: true,
            scaffoldKey: _scaffoldKey,
          ),

          // Scrollable Search Form (Matching hotels.php)
          Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Title Hero
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Book Hotels & Homestays',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF09204B)),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Compare 500,000+ luxury stays & resorts at guaranteed lowest prices',
                          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),

                  // Floating Search Box Card
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: const [BoxShadow(color: Color(0x0C000000), blurRadius: 12, offset: Offset(0, 4))],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Destination
                        InkWell(
                          onTap: _pickDestination,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.location_city, color: Color(0xFF0D3470), size: 22),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('CITY, DESTINATION OR HOTEL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                                      const SizedBox(height: 2),
                                      Text(_city, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0D3470))),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.keyboard_arrow_down, color: Color(0xFF64748B)),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Check-in & Check-out Dates
                        InkWell(
                          onTap: _pickDates,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_month, color: Color(0xFF0D3470), size: 22),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('CHECK-IN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                                      const SizedBox(height: 2),
                                      Text(DateFormat('d MMM yyyy').format(_checkin), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0D3470))),
                                      Text(DateFormat('EEEE').format(_checkin), style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(12)),
                                  child: Text('$nights Nights', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0D3470))),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      const Text('CHECK-OUT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                                      const SizedBox(height: 2),
                                      Text(DateFormat('d MMM yyyy').format(_checkout), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0D3470))),
                                      Text(DateFormat('EEEE').format(_checkout), style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Rooms & Guests Counter
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('ROOMS & GUESTS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.door_front_door, size: 18, color: Color(0xFF0D3470)),
                                      const SizedBox(width: 6),
                                      const Text('Rooms:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                      IconButton(
                                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                                        onPressed: _rooms > 1 ? () => setState(() => _rooms--) : null,
                                      ),
                                      Text('$_rooms', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      IconButton(
                                        icon: const Icon(Icons.add_circle_outline, size: 20),
                                        onPressed: _rooms < 5 ? () => setState(() => _rooms++) : null,
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      const Icon(Icons.person, size: 18, color: Color(0xFF0D3470)),
                                      const SizedBox(width: 6),
                                      const Text('Adults:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                      IconButton(
                                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                                        onPressed: _adults > 1 ? () => setState(() => _adults--) : null,
                                      ),
                                      Text('$_adults', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      IconButton(
                                        icon: const Icon(Icons.add_circle_outline, size: 20),
                                        onPressed: _adults < 10 ? () => setState(() => _adults++) : null,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Green "SEARCH HOTELS" CTA Button
                        SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF68B628), // Green button matching website
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              elevation: 0,
                            ),
                            onPressed: _onSearchHotels,
                            child: const Text(
                              'Search Hotels',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Popular Hotel Destinations
                  const Text('Trending Hotel Destinations', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0D3470))),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: ['Goa', 'Dubai', 'Kashmir', 'Manali', 'Kerala', 'Jaipur'].map((dest) {
                      return ActionChip(
                        label: Text(dest),
                        onPressed: () {
                          setState(() => _city = '$dest, India');
                          _onSearchHotels();
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
    );
  }


}
