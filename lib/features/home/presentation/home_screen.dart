import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/voyogo_header.dart';
import '../../../core/widgets/voyogo_nav_drawer.dart';
import '../../flight/models/airport.dart';
import '../../flight/presentation/airport_picker_sheet.dart';
import '../../hotel/presentation/destination_picker_sheet.dart';
import '../../hotel/providers/hotel_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Active Tab: 'flights' or 'hotels'
  String _activeTab = 'flights';

  // Flight Search State
  String _tripType = 'oneway'; // 'oneway', 'roundtrip', 'multicity'
  String _fareCategory = 'regular'; // 'regular', 'student', 'armed', 'senior'

  Airport _from = Airport(
    city: 'Delhi',
    code: 'DEL',
    airport: 'Indira Gandhi Intl Airport',
    country: 'India',
  );

  Airport _to = Airport(
    city: 'Mumbai',
    code: 'BOM',
    airport: 'Chhatrapati Shivaji Maharaj Intl',
    country: 'India',
  );

  DateTime _deptDate = DateTime.now().add(const Duration(days: 3));
  DateTime? _returnDate;
  int _adults = 1;
  int _children = 0;
  int _infants = 0;
  String _cabinClass = 'Economy';

  // Hotel Search State
  String _hotelCity = '';
  String? _hotelLocationId;
  DateTime _hotelCheckin = DateTime.now().add(const Duration(days: 3));
  DateTime _hotelCheckout = DateTime.now().add(const Duration(days: 7));
  int _hotelRooms = 1;
  int _hotelAdults = 2;
  int _hotelChildren = 0;

  void _swapAirports() {
    setState(() {
      final temp = _from;
      _from = _to;
      _to = temp;
    });
  }

  void _pickAirport(bool isFrom) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AirportPickerSheet(
        title: isFrom ? 'Select Departure City' : 'Select Destination City',
        onSelected: (airport) {
          setState(() {
            if (isFrom) {
              _from = airport;
            } else {
              _to = airport;
            }
          });
        },
      ),
    );
  }

  Future<void> _pickDate(bool isDept) async {
    final first = DateTime.now();
    final initial = isDept ? _deptDate : (_returnDate ?? _deptDate.add(const Duration(days: 4)));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryGreen,
              onPrimary: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isDept) {
          _deptDate = picked;
          if (_returnDate != null && _returnDate!.isBefore(_deptDate)) {
            _returnDate = _deptDate.add(const Duration(days: 3));
          }
        } else {
          _returnDate = picked;
          _tripType = 'roundtrip';
        }
      });
    }
  }

  void _showTravelersModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Select Travelers & Class', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                  const SizedBox(height: 16),
                  _buildCounterRow('Adults', '12+ years', _adults, (val) {
                    if (val >= 1 && val <= 9) {
                      setModalState(() => _adults = val);
                      setState(() {});
                    }
                  }),
                  const SizedBox(height: 12),
                  _buildCounterRow('Children', '2-12 years', _children, (val) {
                    if (val >= 0 && val <= 8) {
                      setModalState(() => _children = val);
                      setState(() {});
                    }
                  }),
                  const SizedBox(height: 12),
                  _buildCounterRow('Infants', 'Under 2 years', _infants, (val) {
                    if (val >= 0 && val <= _adults) {
                      setModalState(() => _infants = val);
                      setState(() {});
                    }
                  }),
                  const SizedBox(height: 20),
                  const Text('Cabin Class', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ['Economy', 'Premium Economy', 'Business'].map((c) {
                      final selected = _cabinClass == c;
                      return ChoiceChip(
                        label: Text(c),
                        selected: selected,
                        selectedColor: AppColors.primaryGreen,
                        labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textDark, fontWeight: FontWeight.w600),
                        onSelected: (val) {
                          if (val) {
                            setModalState(() => _cabinClass = c);
                            setState(() {});
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Apply', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showHotelRoomsGuestsModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Select Rooms & Guests', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                  const SizedBox(height: 16),
                  _buildCounterRow('Rooms', 'Number of rooms', _hotelRooms, (val) {
                    if (val >= 1 && val <= 8) {
                      setModalState(() => _hotelRooms = val);
                      setState(() {});
                    }
                  }),
                  const SizedBox(height: 12),
                  _buildCounterRow('Adults', '12+ years', _hotelAdults, (val) {
                    if (val >= 1 && val <= 16) {
                      setModalState(() => _hotelAdults = val);
                      setState(() {});
                    }
                  }),
                  const SizedBox(height: 12),
                  _buildCounterRow('Children', '0-12 years', _hotelChildren, (val) {
                    if (val >= 0 && val <= 8) {
                      setModalState(() => _hotelChildren = val);
                      setState(() {});
                    }
                  }),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCounterRow(String title, String subtitle, int value, Function(int) onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.textDark)),
            Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
        Row(
          children: [
            IconButton.outlined(
              icon: const Icon(Icons.remove, size: 16),
              onPressed: () => onChanged(value - 1),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('$value', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            IconButton.outlined(
              icon: const Icon(Icons.add, size: 16),
              onPressed: () => onChanged(value + 1),
            ),
          ],
        )
      ],
    );
  }

  void _onSearchFlights() {
    context.push('/flights/results', extra: {
      'from': _from,
      'to': _to,
      'deptDate': _deptDate,
      'returnDate': _returnDate,
      'tripType': _tripType,
      'adults': _adults,
      'children': _children,
      'infants': _infants,
      'cabinClass': _cabinClass,
    });
  }

  void _onSearchHotels() {
    final checkinStr = DateFormat('yyyy-MM-dd').format(_hotelCheckin);
    final checkoutStr = DateFormat('yyyy-MM-dd').format(_hotelCheckout);

    ref.read(hotelProvider.notifier).searchHotels(
      city: _hotelCity,
      checkin: checkinStr,
      checkout: checkoutStr,
      rooms: _hotelRooms,
      adults: _hotelAdults,
      children: _hotelChildren,
      locationId: _hotelLocationId,
    );

    context.push('/hotels/results', extra: {
      'city': _hotelCity,
      'checkin': _hotelCheckin,
      'checkout': _hotelCheckout,
      'rooms': _hotelRooms,
      'adults': _hotelAdults,
      'children': _hotelChildren,
    });
  }

  @override
  Widget build(BuildContext context) {
    final returnDisplayDate = _returnDate ?? _deptDate.add(const Duration(days: 4));

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF1F5F9),
      endDrawer: VoyogoNavDrawer(
        activeKey: _activeTab == 'hotels' ? 'hotels' : 'flights',
        onSelectFlights: () => setState(() => _activeTab = 'flights'),
        onSelectHotels: () => setState(() => _activeTab = 'hotels'),
      ),
      body: Column(
        children: [
          VoyogoHeader(scaffoldKey: _scaffoldKey),

          // 3. MAIN BODY WITH HERO BLUE GRADIENT & FLOATING SEARCH CARD
          Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Stack(
                    children: [
                      // Dark Navy / Blue Gradient Hero Background
                      Container(
                        height: 220,
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.headerNavy, Color(0xFF0F3A75)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Hero Title with Lime Accent
                              RichText(
                                textAlign: TextAlign.center,
                                text: const TextSpan(
                                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                                  children: [
                                    TextSpan(text: 'Book Flight Tickets at '),
                                    TextSpan(text: 'Lowest Airfares', style: TextStyle(color: AppColors.limeAccent)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Compare 500+ domestic & international airlines with zero hidden convenience fees',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Floating Booking Card (Exact Match to Screenshot 2)
                      Container(
                        margin: const EdgeInsets.only(top: 85, left: 14, right: 14, bottom: 20),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Service Switcher (Flights vs Hotels)
                            Row(
                              children: [
                                _serviceTabItem('Flights', Icons.flight, _activeTab == 'flights', () {
                                  setState(() => _activeTab = 'flights');
                                }),
                                const SizedBox(width: 8),
                                _serviceTabItem('Hotels', Icons.hotel, _activeTab == 'hotels', () {
                                  setState(() => _activeTab = 'hotels');
                                }),
                              ],
                            ),
                            const Divider(height: 20, color: AppColors.divider),

                            if (_activeTab == 'flights') ...[
                              // Trip Type Radio Options (One Way, Round Trip, Multi-City)
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    _radioOption('One Way', 'oneway'),
                                    const SizedBox(width: 14),
                                    _radioOption('Round Trip', 'roundtrip'),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),

                              // FROM / TO Group with Floating Swap Button
                              Stack(
                                alignment: Alignment.centerRight,
                                children: [
                                  Column(
                                    children: [
                                      // FROM BOX
                                      _inputBox(
                                        icon: Icons.flight_takeoff,
                                        label: 'FROM',
                                        title: '${_from.city} (${_from.code})',
                                        subtitle: _from.airport,
                                        onTap: () => _pickAirport(true),
                                      ),
                                      const SizedBox(height: 8),
                                      // TO BOX
                                      _inputBox(
                                        icon: Icons.flight_land,
                                        label: 'TO',
                                        title: '${_to.city} (${_to.code})',
                                        subtitle: _to.airport,
                                        onTap: () => _pickAirport(false),
                                      ),
                                    ],
                                  ),
                                  // Floating Swap Button
                                  Positioned(
                                    right: 18,
                                    child: InkWell(
                                      onTap: _swapAirports,
                                      child: Container(
                                        padding: const EdgeInsets.all(7),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF1FCE8),
                                          shape: BoxShape.circle,
                                          border: Border.all(color: AppColors.primaryGreen, width: 1.5),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.08),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(Icons.swap_vert, color: AppColors.primaryGreen, size: 20),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // DEPARTURE & RETURN DATES ROW
                              Row(
                                children: [
                                  Expanded(
                                    child: _dateBox(
                                      icon: Icons.calendar_today,
                                      label: 'DEPARTURE',
                                      dateText: DateFormat('dd/MM/yyyy').format(_deptDate),
                                      subText: DateFormat('EEE, d MMM yyyy').format(_deptDate),
                                      onTap: () => _pickDate(true),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Opacity(
                                      opacity: _tripType == 'roundtrip' ? 1.0 : 0.6,
                                      child: _dateBox(
                                        icon: Icons.calendar_month,
                                        label: 'RETURN',
                                        dateText: _tripType == 'roundtrip'
                                            ? DateFormat('dd/MM/yyyy').format(returnDisplayDate)
                                            : 'Save up to 20%',
                                        subText: _tripType == 'roundtrip'
                                            ? DateFormat('EEE, d MMM yyyy').format(returnDisplayDate)
                                            : 'Add return trip',
                                        onTap: () {
                                          setState(() => _tripType = 'roundtrip');
                                          _pickDate(false);
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // TRAVELERS & CLASS BOX
                              _inputBox(
                                icon: Icons.people,
                                label: 'TRAVELERS & CLASS',
                                title: '${_adults + _children + _infants} Traveler, $_cabinClass',
                                subtitle: 'Click to change',
                                onTap: _showTravelersModal,
                              ),
                              const SizedBox(height: 18),

                              // BIG GREEN SEARCH BUTTON
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryGreen,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    elevation: 0,
                                  ),
                                  icon: const Icon(Icons.search, color: Colors.white, size: 20),
                                  label: const Text(
                                    'Search Flights',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                  onPressed: _onSearchFlights,
                                ),
                              ),
                            ] else ...[
                              // HOTEL SEARCH CARD
                              _inputBox(
                                icon: Icons.location_on,
                                label: 'CITY OR HOTEL',
                                title: _hotelCity,
                                subtitle: 'Destination or hotel name',
                                onTap: () {
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (_) => DestinationPickerSheet(
                                      onSelected: (item) {
                                        setState(() {
                                          _hotelCity = (item['fullName'] ?? item['label'] ?? item['name'] ?? item['city'] ?? '').toString();
                                          _hotelLocationId = (item['id'] ?? item['locationId'])?.toString();
                                        });
                                      },
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: _dateBox(
                                      icon: Icons.calendar_today,
                                      label: 'CHECK-IN',
                                      dateText: DateFormat('dd/MM/yyyy').format(_hotelCheckin),
                                      subText: DateFormat('EEE, d MMM').format(_hotelCheckin),
                                      onTap: () async {
                                        final picked = await showDatePicker(
                                          context: context,
                                          initialDate: _hotelCheckin,
                                          firstDate: DateTime.now(),
                                          lastDate: DateTime.now().add(const Duration(days: 365)),
                                        );
                                        if (picked != null) {
                                          setState(() {
                                            _hotelCheckin = picked;
                                            if (!_hotelCheckout.isAfter(picked)) {
                                              _hotelCheckout = picked.add(const Duration(days: 1));
                                            }
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _dateBox(
                                      icon: Icons.calendar_month,
                                      label: 'CHECK-OUT',
                                      dateText: DateFormat('dd/MM/yyyy').format(_hotelCheckout),
                                      subText: '${_hotelCheckout.difference(_hotelCheckin).inDays} Nights',
                                      onTap: () async {
                                        final firstDate = _hotelCheckin.add(const Duration(days: 1));
                                        final nowPlusYear = DateTime.now().add(const Duration(days: 365));
                                        final lastDate = nowPlusYear.isAfter(firstDate) ? nowPlusYear : firstDate.add(const Duration(days: 365));
                                        final initialDate = _hotelCheckout.isBefore(firstDate)
                                            ? firstDate
                                            : (_hotelCheckout.isAfter(lastDate) ? lastDate : _hotelCheckout);
                                        final picked = await showDatePicker(
                                          context: context,
                                          initialDate: initialDate,
                                          firstDate: firstDate,
                                          lastDate: lastDate,
                                        );
                                        if (picked != null) {
                                          setState(() => _hotelCheckout = picked);
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _inputBox(
                                icon: Icons.hotel,
                                label: 'ROOMS & GUESTS',
                                title: '$_hotelRooms ${_hotelRooms == 1 ? 'Room' : 'Rooms'}, $_hotelAdults ${_hotelAdults == 1 ? 'Adult' : 'Adults'}',
                                subtitle: '$_hotelChildren ${_hotelChildren == 1 ? 'Child' : 'Children'}',
                                onTap: _showHotelRoomsGuestsModal,
                              ),
                              const SizedBox(height: 18),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryGreen,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    elevation: 0,
                                  ),
                                  icon: const Icon(Icons.search, color: Colors.white, size: 20),
                                  label: const Text(
                                    'Search Hotels',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                  onPressed: _onSearchHotels,
                                ),
                              ),
                            ],

                            // Carousel Dots (Matching Website Screenshot 2)
                            const SizedBox(height: 14),
                            Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 18,
                                    height: 5,
                                    decoration: BoxDecoration(color: AppColors.headerNavy, borderRadius: BorderRadius.circular(4)),
                                  ),
                                  const SizedBox(width: 5),
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(3)),
                                  ),
                                  const SizedBox(width: 5),
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(3)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
    );
  }

  Widget _serviceTabItem(String label, IconData icon, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.headerNavy : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: active ? Colors.white : AppColors.textSecondary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: active ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _radioOption(String label, String value) {
    final isSelected = _tripType == value;
    return InkWell(
      onTap: () {
        setState(() {
          _tripType = value;
          if (_tripType == 'roundtrip' && _returnDate == null) {
            _returnDate = _deptDate.add(const Duration(days: 4));
          }
        });
      },
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? AppColors.primaryGreen : AppColors.textSecondary,
                width: isSelected ? 4.5 : 1.5,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _fareTag(String label, IconData? icon, bool active, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFF1FCE8) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: active ? AppColors.primaryGreen : AppColors.inputBorder,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 12, color: active ? AppColors.primaryGreen : AppColors.textSecondary),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.bold : FontWeight.w600,
                  color: active ? AppColors.primaryGreen : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputBox({
    required IconData icon,
    required String label,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.inputBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.5),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              title.isNotEmpty ? title : subtitle,
              style: TextStyle(
                fontSize: title.isNotEmpty ? 16 : 14,
                fontWeight: title.isNotEmpty ? FontWeight.bold : FontWeight.w500,
                color: title.isNotEmpty ? AppColors.textDark : AppColors.textMuted,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (title.isNotEmpty) ...[
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dateBox({
    required IconData icon,
    required String label,
    required String dateText,
    required String subText,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.inputBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 12, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.5),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    dateText,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textDark),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.calendar_month, size: 14, color: AppColors.textSecondary),
              ],
            ),
            const SizedBox(height: 1),
            Text(
              subText,
              style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
