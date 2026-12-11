import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../models/flight.dart';
import '../models/passenger.dart';
import '../services/flight_web_addons_service.dart';

class FlightSsrScreen extends StatefulWidget {
  final Flight flight;
  final Flight? returnFlight;
  final String tui;
  final List<Passenger> passengers;
  final Map<String, String> contact;
  final DateTime deptDate;
  final double reviewAdjustment;

  const FlightSsrScreen({
    super.key,
    required this.flight,
    this.returnFlight,
    required this.tui,
    required this.passengers,
    required this.contact,
    required this.deptDate,
    this.reviewAdjustment = 0.0,
  });

  @override
  State<FlightSsrScreen> createState() => _FlightSsrScreenState();
}

class _FlightSsrScreenState extends State<FlightSsrScreen> {
  bool _loading = true;
  FlightAddonsResponse _addons = const FlightAddonsResponse(sectors: []);
  int _selectedSectorIdx = 0;
  int _selectedPaxIdx = 0;
  String _activeCategory = 'meals'; // meals | baggage | seats | priority

  // Per-sector-and-passenger selections: "${sectorKey}_$paxIdx" -> selected option/seat
  final Map<String, AddonOption> _selectedMeals = {};
  final Map<String, AddonOption> _selectedBaggage = {};
  final Map<String, AddonOption> _selectedPriority = {};
  final Map<String, Set<SeatCell>> _selectedSeats = {};

  String _selKey(String sectorKey) => '${sectorKey}_$_selectedPaxIdx';

  @override
  void initState() {
    super.initState();
    _loadLiveAddons();
  }

  Future<void> _loadLiveAddons() async {
    final paxPayload = widget.passengers
        .map((p) => {
              'title': p.title,
              'firstName': p.firstName,
              'lastName': p.lastName,
              'type': p.type,
              'dob': p.dob,
              'passportNo': p.passportNo,
            })
        .toList();

    final res = await FlightWebAddonsService.fetchAddons(
      passengers: paxPayload,
      contactEmail: widget.contact['email'] ?? '',
      contactMobile: widget.contact['phone'] ?? '',
    );

    if (!mounted) return;

    if (!res.loadedFromServer || res.sectors.isEmpty) {
      setState(() {
        _addons = res;
        _loading = false;
      });
      return;
    }

    final firstSector = res.sectors.first;
    String initialCat = 'meals';
    if (firstSector.hasMeals && firstSector.meals.isNotEmpty) {
      initialCat = 'meals';
    } else if (firstSector.hasBaggage && firstSector.baggage.isNotEmpty) {
      initialCat = 'baggage';
    } else if (firstSector.hasSeats && firstSector.seatRows.isNotEmpty) {
      initialCat = 'seats';
    } else if (firstSector.priority.isNotEmpty) {
      initialCat = 'priority';
    }

    setState(() {
      _addons = res;
      _activeCategory = initialCat;
      _loading = false;
    });
  }

  double get _liveAddonsTotal {
    double total = 0;
    for (final m in _selectedMeals.values) {
      total += m.amount;
    }
    for (final b in _selectedBaggage.values) {
      total += b.amount;
    }
    for (final p in _selectedPriority.values) {
      total += p.amount;
    }
    for (final seats in _selectedSeats.values) {
      for (final s in seats) {
        total += s.fare;
      }
    }
    return total;
  }

  void _goToReview({bool replace = false}) {
    final addonsTotal = _liveAddonsTotal + widget.reviewAdjustment;
    final seatNames = _selectedSeats.values
        .expand((s) => s.map((c) => c.seatNumber))
        .toList();
    final mealNames = _selectedMeals.values.map((m) => m.name).join(', ');
    final bagNames = _selectedBaggage.values.map((b) => b.name).join(', ');

    final extra = {
      'flight': widget.flight,
      'returnFlight': widget.returnFlight,
      'tui': widget.tui,
      'passengers': widget.passengers,
      'contact': widget.contact,
      'deptDate': widget.deptDate,
      'selectedSeats': seatNames,
      'selectedMeal': mealNames.isEmpty ? null : mealNames,
      'selectedBaggage': bagNames.isEmpty ? null : bagNames,
      'addonsTotal': addonsTotal,
    };

    if (replace) {
      context.pushReplacement('/flights/review', extra: extra);
    } else {
      context.push('/flights/review', extra: extra);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF3F6FA),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0A2444),
          foregroundColor: Colors.white,
          title: const Text('Add-on Services'),
        ),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Color(0xFF0A2444)),
              SizedBox(height: 16),
              Text(
                'Checking available add-ons from airline...',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!_addons.loadedFromServer || _addons.sectors.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF3F6FA),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0A2444),
          foregroundColor: Colors.white,
          title: const Text('Add-on Services'),
          actions: [
            TextButton(
              onPressed: () => _goToReview(replace: true),
              child: const Text(
                'Skip',
                style: TextStyle(
                  color: Color(0xFF8CC63F),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            _buildFlightSummaryHeader(),
            if (widget.passengers.isNotEmpty) _buildPassengerSelector(),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_rounded,
                          size: 44, color: Color(0xFF64748B)),
                      const SizedBox(height: 10),
                      const Text(
                        'Could not load live airline add-ons.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          OutlinedButton(
                            onPressed: () {
                              setState(() => _loading = true);
                              _loadLiveAddons();
                            },
                            child: const Text('Retry'),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            onPressed: () => _goToReview(replace: true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.secondary,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Continue to Payment'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final sector = _addons.sectors[_selectedSectorIdx];

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A2444),
        foregroundColor: Colors.white,
        title: const Text(
          'Add-on Services',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: () => _goToReview(),
            child: const Text(
              'Skip',
              style: TextStyle(
                color: Color(0xFF8CC63F),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFlightSummaryHeader(),

          // Sector Tabs (e.g. TRV → MCT, MCT → DMM)
          if (_addons.sectors.length > 1)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(_addons.sectors.length, (i) {
                    final s = _addons.sectors[i];
                    final selected = i == _selectedSectorIdx;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(s.tabLabel),
                        selected: selected,
                        selectedColor: const Color(0xFF0A2444),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : const Color(0xFF1E293B),
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                        onSelected: (_) => setState(() => _selectedSectorIdx = i),
                      ),
                    );
                  }),
                ),
              ),
            ),

          // Category Tabs (Meals | Baggage | Seats | Priority)
          Container(
            color: const Color(0xFF0A2444),
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (sector.hasMeals && sector.meals.isNotEmpty)
                    _buildCategoryChip('meals', Icons.restaurant, 'Meals'),
                  if (sector.hasBaggage && sector.baggage.isNotEmpty)
                    _buildCategoryChip('baggage', Icons.luggage, 'Baggage'),
                  if (sector.hasSeats && sector.seatRows.isNotEmpty)
                    _buildCategoryChip('seats', Icons.event_seat, 'Seats'),
                  if (sector.priority.isNotEmpty)
                    _buildCategoryChip('priority', Icons.bolt, 'Priority'),
                ],
              ),
            ),
          ),

          // Passenger Selector (matching website "< [Mr Abdul Kader] >")
          if (widget.passengers.isNotEmpty) _buildPassengerSelector(),

          Expanded(
            child: _buildCategoryBody(sector),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ADD-ONS TOTAL',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  Text(
                    '₹${_liveAddonsTotal.round()}',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0A2444),
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () => _goToReview(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Continue to Payment',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String key, IconData icon, String label) {
    final active = _activeCategory == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: () => setState(() => _activeCategory = key),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF8CC63F) : Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFlightSummaryHeader() {
    final f = widget.flight;
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${f.fromCode} → ${f.toCode}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0A2444),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  widget.returnFlight != null ? 'Round Trip' : 'Onwards',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${f.airlineName} (${f.flightNumber}) • Dep: ${f.departureTime} • Arr: ${f.arrivalTime} • ${f.duration}',
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF475569),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPassengerSelector() {
    final pax = widget.passengers[_selectedPaxIdx];
    final fullName = '${pax.title} ${pax.firstName} ${pax.lastName}'.trim();
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: _selectedPaxIdx > 0
                    ? () => setState(() => _selectedPaxIdx--)
                    : null,
                icon: const Icon(Icons.chevron_left),
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(widget.passengers.length, (i) {
                      final p = widget.passengers[i];
                      final name = '${p.title} ${p.firstName} ${p.lastName}'.trim();
                      final active = i == _selectedPaxIdx;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          avatar: Icon(
                            Icons.person,
                            size: 16,
                            color: active ? Colors.white : const Color(0xFF0A2444),
                          ),
                          label: Text(name.isEmpty ? '${p.type} ${i + 1}' : name),
                          selected: active,
                          selectedColor: const Color(0xFF0A2444),
                          labelStyle: TextStyle(
                            color: active ? Colors.white : const Color(0xFF1E293B),
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                          onSelected: (_) => setState(() => _selectedPaxIdx = i),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              IconButton(
                onPressed: _selectedPaxIdx < widget.passengers.length - 1
                    ? () => setState(() => _selectedPaxIdx++)
                    : null,
                icon: const Icon(Icons.chevron_right),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Selecting add-ons for: ${fullName.isEmpty ? '${pax.type} ${_selectedPaxIdx + 1}' : fullName} (${pax.type} ${_selectedPaxIdx + 1})',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0D3470),
            ),
          ),
          const Text(
            'Select each traveller above to configure add-ons separately',
            style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBody(AddonSector sector) {
    final sk = _selKey(sector.key);
    switch (_activeCategory) {
      case 'meals':
        return _buildOptionList(
          sector.meals,
          _selectedMeals[sk]?.code,
          (opt) => setState(() {
            if (_selectedMeals[sk]?.code == opt.code) {
              _selectedMeals.remove(sk);
            } else {
              _selectedMeals[sk] = opt;
            }
          }),
          emptyText: sector.mealsNotice.isNotEmpty
              ? sector.mealsNotice
              : 'No paid meals available for this sector.',
        );
      case 'baggage':
        return _buildOptionList(
          sector.baggage,
          _selectedBaggage[sk]?.code,
          (opt) => setState(() {
            if (_selectedBaggage[sk]?.code == opt.code) {
              _selectedBaggage.remove(sk);
            } else {
              _selectedBaggage[sk] = opt;
            }
          }),
          emptyText: 'No extra baggage options available for this sector.',
        );
      case 'priority':
        return _buildOptionList(
          sector.priority,
          _selectedPriority[sk]?.code,
          (opt) => setState(() {
            if (_selectedPriority[sk]?.code == opt.code) {
              _selectedPriority.remove(sk);
            } else {
              _selectedPriority[sk] = opt;
            }
          }),
          emptyText: 'No priority services available for this sector.',
        );
      case 'seats':
      default:
        return _buildSeatGrid(sector);
    }
  }

  Widget _buildOptionList(
    List<AddonOption> options,
    String? selectedCode,
    ValueChanged<AddonOption> onTap, {
    required String emptyText,
  }) {
    if (options.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            emptyText,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: options.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final opt = options[i];
        final selected = opt.code == selectedCode;
        return InkWell(
          onTap: () => onTap(opt),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? const Color(0xFF0A2444) : const Color(0xFFE2E8F0),
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        opt.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      if (opt.description.isNotEmpty && opt.description != opt.name)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            opt.description,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  opt.amount <= 0 ? 'Free' : '₹${opt.amount.round()}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: Color(0xFF0A2444),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected ? Icons.check_circle : Icons.add_circle_outline,
                  color: selected ? const Color(0xFF8CC63F) : const Color(0xFF94A3B8),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSeatGrid(AddonSector sector) {
    if (sector.seatRows.isEmpty) {
      return const Center(
        child: Text(
          'Seat map not available for this sector.',
          style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
        ),
      );
    }

    final sk = _selKey(sector.key);
    final selectedSet = _selectedSeats[sk] ?? <SeatCell>{};
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: sector.seatRows.length,
      itemBuilder: (context, rowIdx) {
        final row = sector.seatRows[rowIdx];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: row.map((cell) {
              if (cell.isEmptySpace) {
                return const SizedBox(width: 36, height: 36);
              }
              final isSelected =
                  selectedSet.any((s) => s.seatNumber == cell.seatNumber);
              return GestureDetector(
                onTap: cell.isBooked
                    ? null
                    : () {
                        setState(() {
                          final set = _selectedSeats.putIfAbsent(
                              sk, () => <SeatCell>{});
                          if (isSelected) {
                            set.removeWhere(
                                (s) => s.seatNumber == cell.seatNumber);
                          } else {
                            set
                              ..clear()
                              ..add(cell);
                          }
                        });
                      },
                child: Container(
                  width: 36,
                  height: 36,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cell.isBooked
                        ? const Color(0xFFE2E8F0)
                        : isSelected
                            ? const Color(0xFF0A2444)
                            : Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF0A2444)
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: Text(
                    cell.seatNumber,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: cell.isBooked
                          ? const Color(0xFF94A3B8)
                          : isSelected
                              ? Colors.white
                              : const Color(0xFF1E293B),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}
