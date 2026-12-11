import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../models/airport.dart';
import 'airport_picker_sheet.dart';

class FlightSearchScreen extends ConsumerStatefulWidget {
  const FlightSearchScreen({super.key});

  @override
  ConsumerState<FlightSearchScreen> createState() => _FlightSearchScreenState();
}

class _FlightSearchScreenState extends ConsumerState<FlightSearchScreen> {
  String _tripType = 'oneway'; // oneway, roundtrip
  Airport _from = Airport(city: 'Delhi', code: 'DEL', airport: 'Indira Gandhi Intl Airport', country: 'India');
  Airport _to = Airport(city: 'Mumbai', code: 'BOM', airport: 'Chhatrapati Shivaji Maharaj Intl', country: 'India');
  
  DateTime _deptDate = DateTime.now().add(const Duration(days: 3));
  DateTime? _returnDate;
  
  int _adults = 1;
  int _children = 0;
  int _infants = 0;
  String _cabinClass = 'Economy';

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
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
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
        }
      });
    }
  }

  void _showTravelersSheet() {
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
                  const Text('Select Travelers & Class', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  const SizedBox(height: 20),
                  _buildCounterRow('Adults', '12+ years', _adults, (val) {
                    if (val >= 1 && val <= 9) {
                      setModalState(() => _adults = val);
                      setState(() {});
                    }
                  }),
                  const SizedBox(height: 16),
                  _buildCounterRow('Children', '2-12 years', _children, (val) {
                    if (val >= 0 && val <= 8) {
                      setModalState(() => _children = val);
                      setState(() {});
                    }
                  }),
                  const SizedBox(height: 16),
                  _buildCounterRow('Infants', 'Under 2 years', _infants, (val) {
                    if (val >= 0 && val <= _adults) {
                      setModalState(() => _infants = val);
                      setState(() {});
                    }
                  }),
                  const SizedBox(height: 24),
                  const Text('Cabin Class', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: ['Economy', 'Premium Economy', 'Business'].map((c) {
                      final selected = _cabinClass == c;
                      return ChoiceChip(
                        label: Text(c),
                        selected: selected,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textPrimary, fontWeight: FontWeight.w600),
                        onSelected: (val) {
                          if (val) {
                            setModalState(() => _cabinClass = c);
                            setState(() {});
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Apply'),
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
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.textPrimary)),
            Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
        Row(
          children: [
            IconButton.outlined(
              icon: const Icon(Icons.remove, size: 18),
              onPressed: () => onChanged(value - 1),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text('$value', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            IconButton.outlined(
              icon: const Icon(Icons.add, size: 18),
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

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEE, d MMM yyyy');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Flights'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Trip Type Toggle
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _tripTypeBtn('One-Way', 'oneway'),
                  ),
                  Expanded(
                    child: _tripTypeBtn('Round-Trip', 'roundtrip'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // From / To Card
            Card(
              child: Stack(
                alignment: Alignment.centerRight,
                children: [
                  Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        leading: const Icon(Icons.flight_takeoff, color: AppColors.primary),
                        title: const Text('From', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        subtitle: Text('${_from.city} (${_from.code})', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                        onTap: () => _pickAirport(true),
                      ),
                      const Divider(height: 1, indent: 60, color: AppColors.divider),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        leading: const Icon(Icons.flight_land, color: AppColors.secondary),
                        title: const Text('To', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        subtitle: Text('${_to.city} (${_to.code})', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                        onTap: () => _pickAirport(false),
                      ),
                    ],
                  ),
                  Positioned(
                    right: 20,
                    child: FloatingActionButton.small(
                      heroTag: 'swapAirports',
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      elevation: 2,
                      onPressed: _swapAirports,
                      child: const Icon(Icons.swap_vert, size: 20),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Date Row
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: InkWell(
                      onTap: () => _pickDate(true),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.calendar_today, size: 14, color: AppColors.primary),
                                SizedBox(width: 6),
                                Text('Departure', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(dateFormat.format(_deptDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (_tripType == 'roundtrip') ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Card(
                      child: InkWell(
                        onTap: () => _pickDate(false),
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.calendar_today, size: 14, color: AppColors.secondary),
                                  SizedBox(width: 6),
                                  Text('Return', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _returnDate != null ? dateFormat.format(_returnDate!) : 'Select Date',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

            // Travelers & Class Card
            Card(
              child: InkWell(
                onTap: _showTravelersSheet,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.people_outline, color: AppColors.primary),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Travelers & Cabin Class', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            const SizedBox(height: 4),
                            Text(
                              '${_adults + _children + _infants} Traveler(s), $_cabinClass',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textMuted),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Search Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.search, color: Colors.white),
                label: const Text('SEARCH FLIGHTS', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                onPressed: _onSearchFlights,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tripTypeBtn(String label, String value) {
    final active = _tripType == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _tripType = value;
          if (_tripType == 'roundtrip' && _returnDate == null) {
            _returnDate = _deptDate.add(const Duration(days: 4));
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: active ? Colors.white : AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
