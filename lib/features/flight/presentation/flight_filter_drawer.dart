import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/flight.dart';
import '../models/paired_itinerary.dart';
import '../services/airport_catalog_service.dart';

class FlightFilterOptions {
  final String sortBy; // 'cheapest' | 'fastest' | 'best_value'
  final String? stopFilter; // null | '0' | '1' | '1+'
  final bool filterRefundable;
  final bool filterNonRefundable;
  final Set<String> depSlots; // 'morning' | 'afternoon' | 'evening' | 'night'
  final Set<String> arrSlots;
  final bool showMultiAirline;
  final Set<String> selectedAirlines;
  final double? maxPrice; // null means full range (no cap)
  final Set<String> connectingAirports;

  const FlightFilterOptions({
    this.sortBy = 'cheapest',
    this.stopFilter,
    this.filterRefundable = false,
    this.filterNonRefundable = false,
    this.depSlots = const {},
    this.arrSlots = const {},
    this.showMultiAirline = true,
    this.selectedAirlines = const {},
    this.maxPrice,
    this.connectingAirports = const {},
  });

  FlightFilterOptions copyWith({
    String? sortBy,
    String? stopFilter,
    bool clearStopFilter = false,
    bool? filterRefundable,
    bool? filterNonRefundable,
    Set<String>? depSlots,
    Set<String>? arrSlots,
    bool? showMultiAirline,
    Set<String>? selectedAirlines,
    double? maxPrice,
    bool clearMaxPrice = false,
    Set<String>? connectingAirports,
  }) {
    return FlightFilterOptions(
      sortBy: sortBy ?? this.sortBy,
      stopFilter: clearStopFilter ? null : (stopFilter ?? this.stopFilter),
      filterRefundable: filterRefundable ?? this.filterRefundable,
      filterNonRefundable: filterNonRefundable ?? this.filterNonRefundable,
      depSlots: depSlots ?? this.depSlots,
      arrSlots: arrSlots ?? this.arrSlots,
      showMultiAirline: showMultiAirline ?? this.showMultiAirline,
      selectedAirlines: selectedAirlines ?? this.selectedAirlines,
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      connectingAirports: connectingAirports ?? this.connectingAirports,
    );
  }

  FlightFilterOptions resetFiltersOnly({bool keepSort = true}) {
    return FlightFilterOptions(sortBy: keepSort ? sortBy : 'cheapest');
  }

  int activeFilterCount(double catalogMaxPrice) {
    var count = 0;
    if (stopFilter != null) count++;
    if (filterRefundable) count++;
    if (filterNonRefundable) count++;
    count += depSlots.length;
    count += arrSlots.length;
    if (!showMultiAirline) count++;
    count += selectedAirlines.length;
    if (maxPrice != null && maxPrice! < catalogMaxPrice - 1) count++;
    count += connectingAirports.length;
    return count;
  }

  static String timeSlotFor(String hhmm) {
    final parts = hhmm.trim().split(':');
    final hr = int.tryParse(parts.isNotEmpty ? parts.first : '') ?? 8;
    if (hr >= 5 && hr < 12) return 'morning';
    if (hr >= 12 && hr < 18) return 'afternoon';
    if (hr >= 18 && hr < 23) return 'evening';
    return 'night';
  }
}

class FilterAirlineSummary {
  final String code;
  final String name;
  final String logo;
  final int count;
  final double minPrice;

  const FilterAirlineSummary({
    required this.code,
    required this.name,
    required this.logo,
    required this.count,
    required this.minPrice,
  });
}

class FilterConnectingAirport {
  final String code;
  final String cityName;
  final int count;

  const FilterConnectingAirport({
    required this.code,
    required this.cityName,
    required this.count,
  });
}

class FlightFilterCatalog {
  final double? nonStopMin;
  final double? oneStopMin;
  final double? onePlusMin;
  final bool hasMultiStops;
  final int refundableCount;
  final int nonRefundableCount;
  final double minPrice;
  final double maxPrice;
  final bool hasPairedMultiOption;
  final List<FilterAirlineSummary> airlines;
  final List<FilterConnectingAirport> connectingAirports;

  const FlightFilterCatalog({
    this.nonStopMin,
    this.oneStopMin,
    this.onePlusMin,
    this.hasMultiStops = false,
    required this.refundableCount,
    required this.nonRefundableCount,
    required this.minPrice,
    required this.maxPrice,
    required this.hasPairedMultiOption,
    required this.airlines,
    required this.connectingAirports,
  });

  factory FlightFilterCatalog.fromResults({
    required List<PairedItinerary> pairedItineraries,
    required List<Flight> onwardFlights,
    required List<Flight> returnFlights,
    required bool usePairedMode,
  }) {
    double? nonStopMin;
    double? oneStopMin;
    double? twoPlusMin;
    var twoPlusCount = 0;
    var refCount = 0;
    var nonRefCount = 0;
    var minP = double.infinity;
    var maxP = 0.0;

    final airlineAccumulator = <String, _MutableAirlineInfo>{};
    final viaCounts = <String, int>{};

    void recordAirline(String rawCode, String rawName, String rawLogo, double price) {
      final code = rawCode.trim().toUpperCase();
      if (code.isEmpty) return;
      final existing = airlineAccumulator[code];
      if (existing == null) {
        airlineAccumulator[code] = _MutableAirlineInfo(
          code: code,
          name: rawName.trim().isNotEmpty ? rawName.trim() : code,
          logo: rawLogo.trim(),
          count: 1,
          minPrice: price,
        );
      } else {
        existing.count++;
        if (price < existing.minPrice) existing.minPrice = price;
        if (existing.logo.isEmpty && rawLogo.trim().isNotEmpty) {
          existing.logo = rawLogo.trim();
        }
      }
    }

    if (usePairedMode && pairedItineraries.isNotEmpty) {
      for (final card in pairedItineraries) {
        final p = card.pairGross;
        if (p <= 0) continue;
        minP = math.min(minP, p);
        maxP = math.max(maxP, p);

        if (card.maxStops == 0) {
          nonStopMin = nonStopMin == null ? p : math.min(nonStopMin, p);
        } else if (card.maxStops == 1) {
          oneStopMin = oneStopMin == null ? p : math.min(oneStopMin, p);
        } else {
          twoPlusCount++;
          twoPlusMin = twoPlusMin == null ? p : math.min(twoPlusMin, p);
        }

        if (card.isRefundable) {
          refCount++;
        } else {
          nonRefCount++;
        }

        // Deduplicate outbound & return airline codes if identical (same as web)
        final cardAirlines = <String, ({String name, String logo})>{
          card.airlineCode: (name: card.airlineName, logo: card.airlineLogo),
          card.returnAirlineCode: (
            name: card.returnAirlineName,
            logo: card.returnAirlineLogo,
          ),
        };
        for (final entry in cardAirlines.entries) {
          recordAirline(entry.key, entry.value.name, entry.value.logo, p);
        }

        for (final v in card.allVias) {
          final vc = v.trim().toUpperCase();
          if (vc.isNotEmpty) {
            viaCounts[vc] = (viaCounts[vc] ?? 0) + 1;
          }
        }
      }
    } else {
      for (final f in onwardFlights) {
        final p = f.price;
        if (p <= 0) continue;
        minP = math.min(minP, p);
        maxP = math.max(maxP, p);

        if (f.stops == 0) {
          nonStopMin = nonStopMin == null ? p : math.min(nonStopMin, p);
        } else if (f.stops == 1) {
          oneStopMin = oneStopMin == null ? p : math.min(oneStopMin, p);
        } else {
          twoPlusCount++;
          twoPlusMin = twoPlusMin == null ? p : math.min(twoPlusMin, p);
        }

        if (f.isRefundable) {
          refCount++;
        } else {
          nonRefCount++;
        }

        recordAirline(f.airlineCode, f.airlineName, f.airlineLogo, p);

        if (f.stops > 0 && f.via.trim().isNotEmpty) {
          for (final part in f.via.split(',')) {
            final vc = part.trim().toUpperCase();
            if (vc.isNotEmpty) {
              viaCounts[vc] = (viaCounts[vc] ?? 0) + 1;
            }
          }
        }
      }

      for (final rf in returnFlights) {
        final rp = rf.price;
        if (rp <= 0) continue;
        final code = rf.airlineCode.trim().toUpperCase();
        if (!airlineAccumulator.containsKey(code)) {
          recordAirline(code, rf.airlineName, rf.airlineLogo, rp);
        }
        if (rf.stops > 0 && rf.via.trim().isNotEmpty) {
          for (final part in rf.via.split(',')) {
            final vc = part.trim().toUpperCase();
            if (vc.isNotEmpty && !viaCounts.containsKey(vc)) {
              viaCounts[vc] = 1;
            }
          }
        }
      }
    }

    final airlines = airlineAccumulator.values
        .map(
          (e) => FilterAirlineSummary(
            code: e.code,
            name: e.name,
            logo: e.logo,
            count: e.count,
            minPrice: e.minPrice,
          ),
        )
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final connecting = viaCounts.entries.map((entry) {
      return FilterConnectingAirport(
        code: entry.key,
        cityName: AirportCatalogService.instance.cityNameForCode(entry.key),
        count: entry.value,
      );
    }).toList()
      ..sort(
        (a, b) => a.cityName.toLowerCase().compareTo(b.cityName.toLowerCase()),
      );

    final resolvedMinP = minP.isFinite ? minP.floorToDouble() : 0.0;
    final resolvedMaxP = maxP > 0 ? maxP.ceilToDouble() : 25000.0;
    final resolvedOnePlusMin = twoPlusMin ?? oneStopMin ?? nonStopMin;

    return FlightFilterCatalog(
      nonStopMin: nonStopMin,
      oneStopMin: oneStopMin,
      onePlusMin: resolvedOnePlusMin,
      hasMultiStops: twoPlusCount > 0,
      refundableCount: refCount,
      nonRefundableCount: nonRefCount,
      minPrice: resolvedMinP,
      maxPrice: math.max(resolvedMinP, resolvedMaxP),
      hasPairedMultiOption: usePairedMode && pairedItineraries.isNotEmpty,
      airlines: airlines,
      connectingAirports: connecting,
    );
  }
}

class _MutableAirlineInfo {
  final String code;
  final String name;
  String logo;
  int count;
  double minPrice;

  _MutableAirlineInfo({
    required this.code,
    required this.name,
    required this.logo,
    required this.count,
    required this.minPrice,
  });
}

Future<FlightFilterOptions?> showVoyogoFilterDrawer({
  required BuildContext context,
  required FlightFilterOptions initialOptions,
  required FlightFilterCatalog catalog,
  required String fromCode,
  required String toCode,
}) {
  return showGeneralDialog<FlightFilterOptions>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Filters & Sort',
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (dialogContext, _, _) {
      return Align(
        alignment: Alignment.centerRight,
        child: FlightFilterDrawer(
          initialOptions: initialOptions,
          catalog: catalog,
          fromCode: fromCode,
          toCode: toCode,
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final slide = Tween<Offset>(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      return SlideTransition(position: slide, child: child);
    },
  );
}

class FlightFilterDrawer extends StatefulWidget {
  final FlightFilterOptions initialOptions;
  final FlightFilterCatalog catalog;
  final String fromCode;
  final String toCode;

  const FlightFilterDrawer({
    super.key,
    required this.initialOptions,
    required this.catalog,
    required this.fromCode,
    required this.toCode,
  });

  @override
  State<FlightFilterDrawer> createState() => _FlightFilterDrawerState();
}

class _FlightFilterDrawerState extends State<FlightFilterDrawer> {
  static const Color _headerBg = Color(0xFF061633);
  static const Color _navy = Color(0xFF0D3470);
  static const Color _limeIcon = Color(0xFF78B722);

  late String _sortBy;
  String? _stopFilter;
  late bool _filterRefundable;
  late bool _filterNonRefundable;
  late Set<String> _depSlots;
  late Set<String> _arrSlots;
  late bool _showMultiAirline;
  late Set<String> _selectedAirlines;
  late double _tempMaxPrice;
  late Set<String> _connectingAirports;
  bool _showAllAirports = false;

  final _priceFmt = NumberFormat.decimalPattern('en_IN');

  @override
  void initState() {
    super.initState();
    _loadFromOptions(widget.initialOptions);
  }

  void _loadFromOptions(FlightFilterOptions o) {
    _sortBy = o.sortBy;
    _stopFilter = o.stopFilter;
    _filterRefundable = o.filterRefundable;
    _filterNonRefundable = o.filterNonRefundable;
    _depSlots = Set<String>.from(o.depSlots);
    _arrSlots = Set<String>.from(o.arrSlots);
    _showMultiAirline = o.showMultiAirline;
    _selectedAirlines = Set<String>.from(o.selectedAirlines);
    final upper = widget.catalog.maxPrice;
    final lower = widget.catalog.minPrice;
    _tempMaxPrice = (o.maxPrice ?? upper).clamp(lower, upper);
    _connectingAirports = Set<String>.from(o.connectingAirports);
  }

  void _resetAll() {
    setState(() {
      _loadFromOptions(
        const FlightFilterOptions(sortBy: 'cheapest'),
      );
      _tempMaxPrice = widget.catalog.maxPrice;
    });
  }

  void _applyAndClose() {
    final isFullRange = _tempMaxPrice >= widget.catalog.maxPrice - 1;
    Navigator.of(context).pop(
      FlightFilterOptions(
        sortBy: _sortBy,
        stopFilter: _stopFilter,
        filterRefundable: _filterRefundable,
        filterNonRefundable: _filterNonRefundable,
        depSlots: Set<String>.from(_depSlots),
        arrSlots: Set<String>.from(_arrSlots),
        showMultiAirline: _showMultiAirline,
        selectedAirlines: Set<String>.from(_selectedAirlines),
        maxPrice: isFullRange ? null : _tempMaxPrice,
        connectingAirports: Set<String>.from(_connectingAirports),
      ),
    );
  }

  String _formatInr(double value) => '₹ ${_priceFmt.format(value.round())}';

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final drawerWidth = math.min(340.0, screenW * 0.88);
    final catalog = widget.catalog;

    return Material(
      color: Colors.white,
      elevation: 16,
      child: SizedBox(
        width: drawerWidth,
        height: double.infinity,
        child: SafeArea(
          child: Column(
            children: [
              _buildDrawerHeader(),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _buildSortBySection(),
                    _buildStopsSection(catalog),
                    _buildFareTypeSection(catalog),
                    _buildTimeSlotsSection(
                      title: 'Departure Times',
                      subtitle: 'From ${widget.fromCode}',
                      selected: _depSlots,
                      onToggle: (slot) => setState(() {
                        if (_depSlots.contains(slot)) {
                          _depSlots.remove(slot);
                        } else {
                          _depSlots.add(slot);
                        }
                      }),
                    ),
                    _buildTimeSlotsSection(
                      title: 'Arrival Times',
                      subtitle: 'At ${widget.toCode}',
                      selected: _arrSlots,
                      onToggle: (slot) => setState(() {
                        if (_arrSlots.contains(slot)) {
                          _arrSlots.remove(slot);
                        } else {
                          _arrSlots.add(slot);
                        }
                      }),
                    ),
                    _buildAirlinesSection(catalog),
                    _buildPriceRangeSection(catalog),
                    if (catalog.connectingAirports.isNotEmpty)
                      _buildConnectingAirportsSection(catalog),
                  ],
                ),
              ),
              _buildStickyFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerHeader() {
    return Container(
      color: _headerBg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          const Icon(Icons.tune, color: _limeIcon, size: 19),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Filters & Sort',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          InkWell(
            onTap: _resetAll,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.rotate_left, size: 13, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'Reset All',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            key: const Key('filter_drawer_close_btn'),
            onTap: () => Navigator.of(context).pop(),
            customBorder: const CircleBorder(),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.12),
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortBySection() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.sort, size: 16, color: _navy),
              SizedBox(width: 6),
              Text(
                'Sort By',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _sortTile(
                  mode: 'cheapest',
                  icon: Icons.payments_outlined,
                  iconColor: const Color(0xFF16A34A),
                  label: 'Cheapest',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _sortTile(
                  mode: 'fastest',
                  icon: Icons.timer_outlined,
                  iconColor: const Color(0xFF2563EB),
                  label: 'Fastest',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _sortTile(
                  mode: 'best_value',
                  icon: Icons.thumb_up_alt_outlined,
                  iconColor: const Color(0xFFD97706),
                  label: 'Best Value',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sortTile({
    required String mode,
    required IconData icon,
    required Color iconColor,
    required String label,
  }) {
    final active = _sortBy == mode;
    return InkWell(
      onTap: () => setState(() => _sortBy = mode),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: active ? _navy : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? _navy : const Color(0xFFCBD5E1),
            width: 1.4,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: active ? Colors.white : iconColor),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStopsSection(FlightFilterCatalog catalog) {
    return _sectionContainer(
      title: 'Stops',
      child: Row(
        children: [
          Expanded(
            child: _stopBox(
              value: '0',
              label: 'Non Stop',
              price: catalog.nonStopMin,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _stopBox(
              value: '1',
              label: '1',
              price: catalog.oneStopMin,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _stopBox(
              value: '1+',
              label: '1+',
              price: catalog.onePlusMin,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stopBox({
    required String value,
    required String label,
    required double? price,
  }) {
    final active = _stopFilter == value;
    final priceText = price != null && price > 0 ? _formatInr(price) : '--';
    return InkWell(
      onTap: () {
        setState(() {
          _stopFilter = active ? null : value;
        });
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFEFF6FF) : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active ? _navy : const Color(0xFFCBD5E1),
            width: 1.4,
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                color: active ? _navy : Colors.black,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              priceText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? _navy : const Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFareTypeSection(FlightFilterCatalog catalog) {
    return _sectionContainer(
      title: 'Fare Type',
      child: Column(
        children: [
          _fareTypeRow(
            label: 'Refundable',
            count: catalog.refundableCount,
            checked: _filterRefundable,
            onChanged: (v) => setState(() => _filterRefundable = v),
          ),
          const SizedBox(height: 8),
          _fareTypeRow(
            label: 'Non-Refundable',
            count: catalog.nonRefundableCount,
            checked: _filterNonRefundable,
            onChanged: (v) => setState(() => _filterNonRefundable = v),
          ),
        ],
      ),
    );
  }

  Widget _fareTypeRow({
    required String label,
    required int count,
    required bool checked,
    required ValueChanged<bool> onChanged,
  }) {
    return InkWell(
      onTap: () => onChanged(!checked),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: Checkbox(
              value: checked,
              activeColor: _navy,
              side: const BorderSide(color: Color(0xFF94A3B8), width: 1.5),
              onChanged: (v) => onChanged(v ?? false),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
          ),
          Text(
            '($count)',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeSlotsSection({
    required String title,
    required String subtitle,
    required Set<String> selected,
    required ValueChanged<String> onToggle,
  }) {
    return _sectionContainer(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _timeBox(
                  slot: 'morning',
                  icon: Icons.wb_sunny_outlined,
                  label: '05am - 12pm',
                  active: selected.contains('morning'),
                  onTap: () => onToggle('morning'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _timeBox(
                  slot: 'afternoon',
                  icon: Icons.wb_sunny,
                  label: '12pm - 6pm',
                  active: selected.contains('afternoon'),
                  onTap: () => onToggle('afternoon'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _timeBox(
                  slot: 'evening',
                  icon: Icons.nights_stay_outlined,
                  label: '6pm - 11pm',
                  active: selected.contains('evening'),
                  onTap: () => onToggle('evening'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _timeBox(
                  slot: 'night',
                  icon: Icons.nightlight_round,
                  label: '11pm - 05am',
                  active: selected.contains('night'),
                  onTap: () => onToggle('night'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timeBox({
    required String slot,
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFEFF6FF) : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active ? _navy : const Color(0xFFCBD5E1),
            width: 1.4,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: active ? _navy : Colors.black),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                  color: active ? _navy : Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAirlinesSection(FlightFilterCatalog catalog) {
    return _sectionContainer(
      title: 'Airlines',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (catalog.hasPairedMultiOption) ...[
            InkWell(
              onTap: () =>
                  setState(() => _showMultiAirline = !_showMultiAirline),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: Checkbox(
                        value: _showMultiAirline,
                        activeColor: _navy,
                        onChanged: (v) =>
                            setState(() => _showMultiAirline = v ?? true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Show Multi-Airline Itineraries',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 12, color: Color(0xFFE2E8F0)),
          ],
          if (catalog.airlines.isEmpty)
            const Text(
              'No airlines available',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            )
          else
            ...catalog.airlines.map((airline) {
              final checked = _selectedAirlines.contains(airline.code);
              return InkWell(
                onTap: () {
                  setState(() {
                    if (checked) {
                      _selectedAirlines.remove(airline.code);
                    } else {
                      _selectedAirlines.add(airline.code);
                    }
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: const Color(0xFFF8FAFC),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: airline.logo.isNotEmpty
                            ? Image.network(
                                airline.logo,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) =>
                                    _miniAirlineCode(airline.code),
                              )
                            : _miniAirlineCode(airline.code),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${airline.name} (${airline.count})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formatInr(airline.minPrice),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Checkbox(
                          value: checked,
                          activeColor: _navy,
                          side: const BorderSide(
                            color: Color(0xFF94A3B8),
                            width: 1.5,
                          ),
                          onChanged: (v) {
                            setState(() {
                              if (v == true) {
                                _selectedAirlines.add(airline.code);
                              } else {
                                _selectedAirlines.remove(airline.code);
                              }
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _miniAirlineCode(String code) {
    return Container(
      color: _navy,
      alignment: Alignment.center,
      child: Text(
        code,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildPriceRangeSection(FlightFilterCatalog catalog) {
    final minVal = catalog.minPrice;
    final rawMax = catalog.maxPrice;
    final hasRange = rawMax > minVal + 1;
    final sliderMax = hasRange ? rawMax : minVal + 1;
    final sliderVal = _tempMaxPrice.clamp(minVal, sliderMax);

    return _sectionContainer(
      title: 'Price Range',
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: _navy,
              inactiveTrackColor: const Color(0xFFCBD5E1),
              thumbColor: _navy,
              overlayColor: _navy.withValues(alpha: 0.14),
              trackHeight: 4,
            ),
            child: Slider(
              min: minVal,
              max: sliderMax,
              value: sliderVal,
              onChanged: hasRange
                  ? (v) => setState(() => _tempMaxPrice = v)
                  : null,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatInr(minVal),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.black,
                ),
              ),
              Text(
                _formatInr(sliderVal),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.black,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConnectingAirportsSection(FlightFilterCatalog catalog) {
    final allHubs = catalog.connectingAirports;
    final visibleCount = _showAllAirports || allHubs.length <= 5
        ? allHubs.length
        : 5;
    final visible = allHubs.take(visibleCount).toList();
    final remaining = allHubs.length - 5;

    return _sectionContainer(
      title: 'Connecting Airports',
      showBottomBorder: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...visible.map((hub) {
            final checked = _connectingAirports.contains(hub.code);
            return InkWell(
              onTap: () {
                setState(() {
                  if (checked) {
                    _connectingAirports.remove(hub.code);
                  } else {
                    _connectingAirports.add(hub.code);
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: Checkbox(
                        value: checked,
                        activeColor: _navy,
                        side: const BorderSide(
                          color: Color(0xFF94A3B8),
                          width: 1.5,
                        ),
                        onChanged: (v) {
                          setState(() {
                            if (v == true) {
                              _connectingAirports.add(hub.code);
                            } else {
                              _connectingAirports.remove(hub.code);
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        hub.cityName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          if (remaining > 0)
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () =>
                  setState(() => _showAllAirports = !_showAllAirports),
              child: Text(
                _showAllAirports ? '- Show Fewer Airports' : '+ $remaining Airports',
                style: const TextStyle(
                  color: Color(0xFF2563EB),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionContainer({
    required String title,
    required Widget child,
    bool showBottomBorder = true,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: showBottomBorder
            ? const Border(bottom: BorderSide(color: Color(0xFFE2E8F0)))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _buildStickyFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        boxShadow: [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 12,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: const Color(0xFFF1F5F9),
                foregroundColor: const Color(0xFF475569),
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: _resetAll,
              icon: const Icon(Icons.rotate_left, size: 15),
              label: const Text(
                'Reset',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 11),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: _applyAndClose,
              icon: const Text(
                'Apply Filters',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
              label: const Icon(Icons.check, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}
