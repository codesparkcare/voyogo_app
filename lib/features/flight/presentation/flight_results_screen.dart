import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/voyogo_header.dart';
import '../../../core/widgets/voyogo_nav_drawer.dart';
import '../models/airport.dart';
import '../models/flight.dart';
import '../models/paired_itinerary.dart';
import '../providers/flight_provider.dart';
import '../services/airport_catalog_service.dart';
import 'airport_picker_sheet.dart';
import 'flight_fare_rules_modal.dart';
import 'flight_filter_drawer.dart';
import 'paired_intl_flight_card.dart';

class FlightResultsScreen extends ConsumerStatefulWidget {
  final Airport from;
  final Airport to;
  final DateTime deptDate;
  final DateTime? returnDate;
  final String tripType;
  final int adults;
  final int children;
  final int infants;
  final String cabinClass;

  const FlightResultsScreen({
    super.key,
    required this.from,
    required this.to,
    required this.deptDate,
    this.returnDate,
    required this.tripType,
    required this.adults,
    required this.children,
    required this.infants,
    required this.cabinClass,
  });

  @override
  ConsumerState<FlightResultsScreen> createState() =>
      _FlightResultsScreenState();
}

class _FlightResultsScreenState extends ConsumerState<FlightResultsScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late Airport _currFrom;
  late Airport _currTo;
  late DateTime _currDeptDate;
  late DateTime? _currReturnDate;
  late String _currTripType;
  late int _currAdults;
  late int _currChildren;
  late int _currInfants;
  late String _currCabinClass;

  // International view mode: 0 = Paired Special Fares, 1 = Mix & Match Columns
  int _intlMode = 0;

  // Sector selection for Mix & Match / Domestic Round-Trip / Multi-City
  int _activeSectorTab = 0; // 0 = Departure, 1 = Return
  String? _selectedOnwardId;
  String? _selectedReturnId;
  int _activeMultiLeg = 0;
  final Map<int, String> _selectedMultiLegIds = {};

  // Filters & Sorting matching Voyogo web (flight_results.php)
  FlightFilterOptions _filters = const FlightFilterOptions();

  final Set<String> _expandedDetails = {};

  final _currency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _currFrom = widget.from;
    _currTo = widget.to;
    _currDeptDate = widget.deptDate;
    _currReturnDate = widget.returnDate;
    _currTripType = widget.tripType;
    _currAdults = widget.adults;
    _currChildren = widget.children;
    _currInfants = widget.infants;
    _currCabinClass = widget.cabinClass;

    AirportCatalogService.instance.ensureLoaded();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _executeSearch();
    });
  }

  void _executeSearch() {
    ref.read(flightProvider.notifier).searchFlights(
          tripType: _currTripType,
          from: _currFrom.code,
          to: _currTo.code,
          fromLabel: '${_currFrom.city} (${_currFrom.code})',
          toLabel: '${_currTo.city} (${_currTo.code})',
          departureDate: DateFormat('yyyy-MM-dd').format(_currDeptDate),
          returnDate: _currReturnDate != null
              ? DateFormat('yyyy-MM-dd').format(_currReturnDate!)
              : null,
          adults: _currAdults,
          children: _currChildren,
          infants: _currInfants,
          cabinClass: _currCabinClass,
        );
  }

  void _showFareRules(Flight flight) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FlightFareRulesModal(flight: flight),
    );
  }

  void _onProceedToBooking({
    required Flight onwardFlight,
    Flight? returnFlight,
    String? tui,
    PairedItinerary? pairedCard,
    ValidPairMeta? pairMeta,
  }) {
    final searchState = ref.read(flightProvider);
    final resolvedTui = (tui != null && tui.isNotEmpty)
        ? tui
        : (onwardFlight.tui.isNotEmpty
            ? onwardFlight.tui
            : (searchState.tui ?? ''));
    context.push('/flights/passengers', extra: {
      'flight': onwardFlight,
      'returnFlight': returnFlight,
      'tui': resolvedTui,
      'adults': _currAdults,
      'children': _currChildren,
      'infants': _currInfants,
      'deptDate': _currDeptDate,
      'cabinClass': _currCabinClass,
      'returnDate': _currReturnDate,
      'fromCity': '${_currFrom.city} (${_currFrom.code})',
      'toCity': '${_currTo.city} (${_currTo.code})',
      'searchFareType': pairedCard?.searchFareType ?? onwardFlight.fareType,
      'pairedGrossFare': pairMeta?.pairGross,
      'pairedNetFare': pairMeta?.pairNet,
      'onwardSpAmount': pairMeta?.spOnwardAmount,
      'returnSpAmount': pairMeta?.spReturnAmount,
      'returnTui': pairMeta?.returnTui ?? pairedCard?.returnTui,
      'isInternational': searchState.isInternational ||
          !_currFrom.isDomestic ||
          !_currTo.isDomestic,
    });
  }



  bool _matchesStopFilter(int stops, {required bool hasMultiStops}) {
    final sf = _filters.stopFilter;
    if (sf == null) return true;
    if (sf == '0') return stops == 0;
    if (sf == '1') return stops == 1;
    if (sf == '1+') return hasMultiStops ? stops >= 2 : stops >= 1;
    return true;
  }

  bool _matchesFareType(bool isRefundable) {
    if (_filters.filterRefundable && !_filters.filterNonRefundable) {
      return isRefundable;
    }
    if (_filters.filterNonRefundable && !_filters.filterRefundable) {
      return !isRefundable;
    }
    return true;
  }

  List<PairedItinerary> _applyPairedFiltersAndSort(List<PairedItinerary> list) {
    final hasMultiStops = list.any((p) => p.maxStops >= 2);
    var result = list.where((p) {
      if (!_filters.showMultiAirline && p.isMultiAirline) return false;
      if (!_matchesStopFilter(p.maxStops, hasMultiStops: hasMultiStops)) {
        return false;
      }
      if (!_matchesFareType(p.isRefundable)) return false;

      if (_filters.depSlots.isNotEmpty) {
        if (p.onwardOptions.isEmpty) return false;
        final depSlot = FlightFilterOptions.timeSlotFor(
          p.onwardOptions.first.departureTime,
        );
        if (!_filters.depSlots.contains(depSlot)) return false;
      }
      if (_filters.arrSlots.isNotEmpty) {
        if (p.onwardOptions.isEmpty) return false;
        final arrSlot = FlightFilterOptions.timeSlotFor(
          p.onwardOptions.first.arrivalTime,
        );
        if (!_filters.arrSlots.contains(arrSlot)) return false;
      }
      if (_filters.selectedAirlines.isNotEmpty &&
          !_filters.selectedAirlines.contains(p.airlineCode) &&
          !_filters.selectedAirlines.contains(p.returnAirlineCode)) {
        return false;
      }
      if (_filters.maxPrice != null && p.pairGross > _filters.maxPrice! + 1.0) {
        return false;
      }
      if (_filters.connectingAirports.isNotEmpty) {
        if (p.maxStops <= 0) return false;
        final hasVia = p.allVias.any(
          (v) => _filters.connectingAirports.contains(v.trim().toUpperCase()),
        );
        if (!hasVia) return false;
      }
      return true;
    }).toList();

    result.sort((a, b) {
      if (_filters.sortBy == 'fastest') {
        final cmp = a.totalDurationMins.compareTo(b.totalDurationMins);
        if (cmp != 0) return cmp;
        final stopCmp = a.maxStops.compareTo(b.maxStops);
        return stopCmp != 0 ? stopCmp : a.pairGross.compareTo(b.pairGross);
      }
      if (_filters.sortBy == 'best_value') {
        final cmp = a.bestValueScore.compareTo(b.bestValueScore);
        if (cmp != 0) return cmp;
        return a.pairGross.compareTo(b.pairGross);
      }
      final cmp = a.pairGross.compareTo(b.pairGross);
      if (cmp != 0) return cmp;
      final stopCmp = a.maxStops.compareTo(b.maxStops);
      return stopCmp != 0
          ? stopCmp
          : a.totalDurationMins.compareTo(b.totalDurationMins);
    });
    return result;
  }

  List<Flight> _applySingleLegFiltersAndSort(
    List<Flight> list, {
    required bool applyMaxPrice,
  }) {
    final hasMultiStops = list.any((f) => f.stops >= 2);
    var result = list.where((f) {
      if (!_matchesStopFilter(f.stops, hasMultiStops: hasMultiStops)) {
        return false;
      }
      if (!_matchesFareType(f.isRefundable)) return false;
      if (_filters.depSlots.isNotEmpty &&
          !_filters.depSlots.contains(
            FlightFilterOptions.timeSlotFor(f.departureTime),
          )) {
        return false;
      }
      if (_filters.arrSlots.isNotEmpty &&
          !_filters.arrSlots.contains(
            FlightFilterOptions.timeSlotFor(f.arrivalTime),
          )) {
        return false;
      }
      if (_filters.selectedAirlines.isNotEmpty &&
          !_filters.selectedAirlines.contains(f.airlineCode)) {
        return false;
      }
      if (applyMaxPrice &&
          _filters.maxPrice != null &&
          f.price > _filters.maxPrice! + 1.0) {
        return false;
      }
      if (_filters.connectingAirports.isNotEmpty) {
        if (f.stops <= 0) return false;
        final vias = f.via
            .split(',')
            .map((v) => v.trim().toUpperCase())
            .where((v) => v.isNotEmpty);
        if (!vias.any(_filters.connectingAirports.contains)) return false;
      }
      return true;
    }).toList();

    result.sort((a, b) {
      if (_filters.sortBy == 'fastest') {
        final cmp = a.durationMinutes.compareTo(b.durationMinutes);
        if (cmp != 0) return cmp;
        final stopCmp = a.stops.compareTo(b.stops);
        return stopCmp != 0 ? stopCmp : a.price.compareTo(b.price);
      }
      if (_filters.sortBy == 'best_value') {
        final scoreA = a.price + (a.durationMinutes * 8.0);
        final scoreB = b.price + (b.durationMinutes * 8.0);
        final cmp = scoreA.compareTo(scoreB);
        if (cmp != 0) return cmp;
        return a.price.compareTo(b.price);
      }
      final cmp = a.price.compareTo(b.price);
      if (cmp != 0) return cmp;
      final stopCmp = a.stops.compareTo(b.stops);
      return stopCmp != 0
          ? stopCmp
          : a.durationMinutes.compareTo(b.durationMinutes);
    });
    return result;
  }

  Flight? _resolveSelectedFlight(List<Flight> list, String? selectedId) {
    if (list.isEmpty) return null;
    if (selectedId == null) return list.first;
    return list.firstWhere(
      (f) => f.flightId == selectedId,
      orElse: () => list.first,
    );
  }

  double _legTotalFare(Flight f) {
    if (f.isTotalGroupFare) return f.price;
    final chargeable = math.max(1, _currAdults + _currChildren);
    return f.price * chargeable;
  }

  void _resetAllFilters() {
    setState(() {
      _filters = const FlightFilterOptions(sortBy: 'cheapest');
    });
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(flightProvider);
    final isRoundTrip = _currTripType == 'roundtrip';
    final isMultiCity = _currTripType == 'multicity';
    final hasPairedIntl = isRoundTrip && searchState.pairedItineraries.isNotEmpty;
    final showingPairedCards = hasPairedIntl && _intlMode == 0;

    final filterCatalog = FlightFilterCatalog.fromResults(
      pairedItineraries: searchState.pairedItineraries,
      onwardFlights: searchState.flights,
      returnFlights: searchState.returnFlights,
      usePairedMode: showingPairedCards,
    );
    final activeFilterCount =
        _filters.activeFilterCount(filterCatalog.maxPrice);

    final pairedCards = hasPairedIntl
        ? _applyPairedFiltersAndSort(searchState.pairedItineraries)
        : const <PairedItinerary>[];
    final onwardFlights = _applySingleLegFiltersAndSort(
      searchState.flights,
      applyMaxPrice: !showingPairedCards,
    );
    final returnFlights = _applySingleLegFiltersAndSort(
      searchState.returnFlights,
      applyMaxPrice: !showingPairedCards,
    );

    final selectedOnwardFlight =
        _resolveSelectedFlight(onwardFlights, _selectedOnwardId);
    final selectedReturnFlight =
        _resolveSelectedFlight(returnFlights, _selectedReturnId);

    final totalTravelers = _currAdults + _currChildren + _currInfants;
    final displayedCount = showingPairedCards
        ? pairedCards.length
        : (isRoundTrip
            ? (_activeSectorTab == 0 ? onwardFlights.length : returnFlights.length)
            : onwardFlights.length);

    final showStickyBar = isRoundTrip &&
        !showingPairedCards &&
        selectedOnwardFlight != null &&
        selectedReturnFlight != null;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      endDrawer: const VoyogoNavDrawer(activeKey: 'flights'),
      body: Column(
        children: [
          VoyogoHeader(
            showBackButton: true,
            scaffoldKey: _scaffoldKey,
          ),
          Expanded(
              child: searchState.isLoading
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: Color(0xFF0D3470)),
                          SizedBox(height: 16),
                          Text(
                            'Searching live flights across all airlines...',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  : searchState.error != null
                      ? _buildErrorState(searchState.error!)
                      : CustomScrollView(
                          slivers: [
                            SliverPadding(
                              padding: EdgeInsets.only(
                                left: 12,
                                right: 12,
                                top: 12,
                                bottom: showStickyBar ? 136 : 24,
                              ),
                              sliver: SliverMainAxisGroup(
                                slivers: [
                                  SliverToBoxAdapter(
                                    child: Column(
                                      children: [
                                        _buildModifySearchCard(isRoundTrip, totalTravelers),
                                        const SizedBox(height: 14),
                                        _buildControlsSection(
                                          filterCatalog: filterCatalog,
                                          activeFilterCount: activeFilterCount,
                                          displayedCount: displayedCount,
                                          hasPairedIntl: hasPairedIntl,
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                    ),
                                  ),
                                  if (showingPairedCards)
                                    SliverToBoxAdapter(
                                      child: _buildPairedIntlList(
                                        pairedCards,
                                        activeFilterCount: activeFilterCount,
                                      ),
                                    )
                                  else if (isRoundTrip)
                                    SliverToBoxAdapter(
                                      child: _buildRoundTripColumnsView(
                                        onwardFlights: onwardFlights,
                                        returnFlights: returnFlights,
                                        selectedOnward: selectedOnwardFlight,
                                        selectedReturn: selectedReturnFlight,
                                        totalTravelers: totalTravelers,
                                        activeFilterCount: activeFilterCount,
                                      ),
                                    )
                                  else if (isMultiCity)
                                    SliverToBoxAdapter(
                                      child: _buildMultiCityView(
                                        onwardFlights,
                                        totalTravelers,
                                        activeFilterCount: activeFilterCount,
                                      ),
                                    )
                                  else ...[
                                    SliverToBoxAdapter(
                                      child: Column(
                                        children: [
                                          _buildSectorHeaderBanner(
                                            isDepart: true,
                                            from: _currFrom.code,
                                            to: _currTo.code,
                                            date: _currDeptDate,
                                          ),
                                          const SizedBox(height: 12),
                                          if (onwardFlights.isEmpty)
                                            _buildEmptyFlightsBox(activeFilterCount: activeFilterCount),
                                        ],
                                      ),
                                    ),
                                    if (onwardFlights.isNotEmpty)
                                      SliverList.builder(
                                        itemCount: onwardFlights.length,
                                        itemBuilder: (context, index) {
                                          final f = onwardFlights[index];
                                          return _buildFlightOptionCard(
                                            flight: f,
                                            isSelectable: false,
                                            isSelected: false,
                                            totalTravelers: totalTravelers,
                                            onSelect: () => _onProceedToBooking(onwardFlight: f),
                                          );
                                        },
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
            ),
            if (showStickyBar)
              _buildRoundTripStickyBar(
                selectedOnwardFlight,
                selectedReturnFlight,
              ),
          ],
        ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D3470),
                foregroundColor: Colors.white,
              ),
              onPressed: _executeSearch,
              child: const Text('Retry Search'),
            ),
          ],
        ),
      ),
    );
  }



  Widget _buildModifySearchCard(bool isRoundTrip, int totalTravelers) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _summaryMetaBlock(
                      label: 'FROM',
                      value: '${_currFrom.city} (${_currFrom.code})',
                      subtitle: '${_currFrom.code}, Airport',
                    ),
                    const SizedBox(height: 12),
                    _summaryMetaBlock(
                      label: 'DEPARTURE',
                      value: DateFormat("d MMM''yy").format(_currDeptDate),
                      subtitle: DateFormat('EEEE').format(_currDeptDate),
                    ),
                    const SizedBox(height: 12),
                    _summaryMetaBlock(
                      label: 'TRAVELLERS & CLASS',
                      value:
                          '${totalTravelers.toString().padLeft(2, '0')} Traveller${totalTravelers > 1 ? 's' : ''}',
                      subtitle: _currCabinClass,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _summaryMetaBlock(
                      label: 'TO',
                      value: '${_currTo.city} (${_currTo.code})',
                      subtitle: '${_currTo.code}, Airport',
                    ),
                    if (isRoundTrip && _currReturnDate != null) ...[
                      const SizedBox(height: 12),
                      _summaryMetaBlock(
                        label: 'RETURN',
                        value: DateFormat("d MMM''yy").format(_currReturnDate!),
                        subtitle: DateFormat('EEEE').format(_currReturnDate!),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              onPressed: _openModifySearchModal,
              icon: const Icon(Icons.search, size: 18),
              label: const Text(
                'MODIFY SEARCH',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryMetaBlock({
    required String label,
    required String value,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: AppColors.textSecondary,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0D3470),
          ),
        ),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildControlsSection({
    required FlightFilterCatalog filterCatalog,
    required int activeFilterCount,
    required int displayedCount,
    required bool hasPairedIntl,
  }) {
    final filterCount = activeFilterCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF0D3470),
                side: const BorderSide(color: Color(0xFF0D3470), width: 1.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              onPressed: () => _openFilterDrawer(filterCatalog),
              icon: const Icon(Icons.tune, size: 18),
              label: Text(
                filterCount > 0
                    ? 'Filters & Sort ($filterCount)'
                    : 'Filters & Sort',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
            ),
            if (filterCount > 0)
              TextButton(
                onPressed: _resetAllFilters,
                child: const Text(
                  'Reset',
                  style: TextStyle(
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),

        // Web-matching sort pills: Best Value | Cheapest | Fastest
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _sortChip(
              mode: 'best_value',
              icon: Icons.thumb_up_alt_outlined,
              label: 'Best Value',
              iconColor: const Color(0xFFD97706),
            ),
            _sortChip(
              mode: 'cheapest',
              icon: Icons.payments_outlined,
              label: 'Cheapest',
              iconColor: const Color(0xFF16A34A),
            ),
            _sortChip(
              mode: 'fastest',
              icon: Icons.timer_outlined,
              label: 'Fastest',
              iconColor: const Color(0xFF2563EB),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Showing X flights pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            'Showing $displayedCount flight${displayedCount == 1 ? '' : 's'}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0D3470),
            ),
          ),
        ),

        // International Round-Trip Mode Toggle (Paired Special Fares vs Mix & Match Columns)
        if (hasPairedIntl) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _intlModeTab(
                    label: 'Paired Special Fares',
                    selected: _intlMode == 0,
                    onTap: () => setState(() {
                      _intlMode = 0;
                      _filters = _filters.copyWith(clearMaxPrice: true);
                    }),
                  ),
                ),
                Expanded(
                  child: _intlModeTab(
                    label: 'Mix & Match Columns',
                    selected: _intlMode == 1,
                    onTap: () => setState(() {
                      _intlMode = 1;
                      _filters = _filters.copyWith(clearMaxPrice: true);
                    }),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _sortChip({
    required String mode,
    required IconData icon,
    required String label,
    required Color iconColor,
  }) {
    final active = _filters.sortBy == mode;
    return InkWell(
      onTap: () => setState(
        () => _filters = _filters.copyWith(sortBy: mode),
      ),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF0D3470) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? const Color(0xFF0D3470) : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: active ? Colors.white : iconColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _intlModeTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0D3470) : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF334155),
          ),
        ),
      ),
    );
  }

  Widget _buildPairedIntlList(
    List<PairedItinerary> pairedCards, {
    required int activeFilterCount,
  }) {
    if (pairedCards.isEmpty) {
      return _buildEmptyFlightsBox(activeFilterCount: activeFilterCount);
    }
    final retDate = _currReturnDate ?? _currDeptDate.add(const Duration(days: 7));
    return Column(
      children: pairedCards.asMap().entries.map((entry) {
        final idx = entry.key;
        final card = entry.value;
        return PairedIntlFlightCard(
          key: ValueKey(card.cardId),
          card: card,
          index: idx,
          deptDate: _currDeptDate,
          returnDate: retDate,
          cabinClass: _currCabinClass,
          currency: _currency,
          onShowFareRules: _showFareRules,
          onBook: (onward, ret, pairMeta) {
            _onProceedToBooking(
              onwardFlight: onward,
              returnFlight: ret,
              tui: pairMeta.tui,
              pairedCard: card,
              pairMeta: pairMeta,
            );
          },
        );
      }).toList(),
    );
  }

  Widget _buildRoundTripColumnsView({
    required List<Flight> onwardFlights,
    required List<Flight> returnFlights,
    required Flight? selectedOnward,
    required Flight? selectedReturn,
    required int totalTravelers,
    required int activeFilterCount,
  }) {
    final retDate = _currReturnDate ?? _currDeptDate.add(const Duration(days: 7));
    final showingDepart = _activeSectorTab == 0;
    final activeFlights = showingDepart ? onwardFlights : returnFlights;
    final selectedId = showingDepart
        ? selectedOnward?.flightId
        : selectedReturn?.flightId;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _sectorTabTile(
                isActive: showingDepart,
                icon: Icons.flight_takeoff,
                title: 'DEPARTURE',
                route: '${_currFrom.code} → ${_currTo.code}',
                dateLabel: DateFormat('d MMM, E').format(_currDeptDate),
                onTap: () => setState(() => _activeSectorTab = 0),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _sectorTabTile(
                isActive: !showingDepart,
                icon: Icons.flight_land,
                title: 'RETURN',
                route: '${_currTo.code} → ${_currFrom.code}',
                dateLabel: DateFormat('d MMM, E').format(retDate),
                onTap: () => setState(() => _activeSectorTab = 1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildSectorHeaderBanner(
          isDepart: showingDepart,
          from: showingDepart ? _currFrom.code : _currTo.code,
          to: showingDepart ? _currTo.code : _currFrom.code,
          date: showingDepart ? _currDeptDate : retDate,
        ),
        Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              left: BorderSide(color: AppColors.border),
              right: BorderSide(color: AppColors.border),
              bottom: BorderSide(color: AppColors.border),
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(10)),
          ),
          padding: const EdgeInsets.all(12),
          child: activeFlights.isEmpty
              ? _buildEmptyFlightsBox(
                  compact: true,
                  activeFilterCount: activeFilterCount,
                )
              : Column(
                  children: activeFlights.map((f) {
                    return _buildFlightOptionCard(
                      flight: f,
                      isSelectable: true,
                      isSelected: f.flightId == selectedId,
                      totalTravelers: totalTravelers,
                      onSelect: () {
                        setState(() {
                          if (showingDepart) {
                            _selectedOnwardId = f.flightId;
                          } else {
                            _selectedReturnId = f.flightId;
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _sectorTabTile({
    required bool isActive,
    required IconData icon,
    required String title,
    required String route,
    required String dateLabel,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF0D3470) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isActive ? const Color(0xFF0D3470) : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: isActive ? Colors.white70 : AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isActive ? Colors.white70 : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              route,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isActive ? Colors.white : AppColors.textDark,
              ),
            ),
            Text(
              dateLabel,
              style: TextStyle(
                fontSize: 11.5,
                color: isActive ? Colors.white70 : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMultiCityView(
    List<Flight> onwardFlights,
    int totalTravelers, {
    required int activeFilterCount,
  }) {
    final selectedId = _selectedMultiLegIds[_activeMultiLeg];
    final selectedFlight = _resolveSelectedFlight(onwardFlights, selectedId);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _activeMultiLeg = 0),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _activeMultiLeg == 0
                        ? const Color(0xFF0D3470)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    'Leg 1: ${_currFrom.code} → ${_currTo.code}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: _activeMultiLeg == 0
                          ? Colors.white
                          : const Color(0xFF0D3470),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _activeMultiLeg = 1),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _activeMultiLeg == 1
                        ? const Color(0xFF0D3470)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    'Leg 2: ${_currTo.code} → ${_currFrom.code}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: _activeMultiLeg == 1
                          ? Colors.white
                          : const Color(0xFF0D3470),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (onwardFlights.isEmpty)
          _buildEmptyFlightsBox(activeFilterCount: activeFilterCount)
        else
          ...onwardFlights.map(
            (f) => _buildFlightOptionCard(
              flight: f,
              isSelectable: true,
              isSelected: f.flightId == selectedFlight?.flightId,
              totalTravelers: totalTravelers,
              onSelect: () => setState(
                () => _selectedMultiLegIds[_activeMultiLeg] = f.flightId,
              ),
            ),
          ),
        if (selectedFlight != null)
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => _onProceedToBooking(onwardFlight: selectedFlight),
              child: const Text(
                'PROCEED MULTI-CITY BOOKING',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOneWayView(
    List<Flight> flights,
    int totalTravelers, {
    required int activeFilterCount,
  }) {
    return Column(
      children: [
        _buildSectorHeaderBanner(
          isDepart: true,
          from: _currFrom.code,
          to: _currTo.code,
          date: _currDeptDate,
        ),
        const SizedBox(height: 12),
        if (flights.isEmpty)
          _buildEmptyFlightsBox(activeFilterCount: activeFilterCount)
        else
          ...flights.map(
            (f) => _buildFlightOptionCard(
              flight: f,
              isSelectable: false,
              isSelected: false,
              totalTravelers: totalTravelers,
              onSelect: () => _onProceedToBooking(onwardFlight: f),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyFlightsBox({
    bool compact = false,
    required int activeFilterCount,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 24 : 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: compact ? null : Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.flight_takeoff, size: 42, color: AppColors.textMuted),
          const SizedBox(height: 10),
          const Text(
            'No matching flights found',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0D3470),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try clearing active filters or modifying your travel dates.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          if (activeFilterCount > 0) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _resetAllFilters,
              child: const Text('Reset Filters'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectorHeaderBanner({
    required bool isDepart,
    required String from,
    required String to,
    required DateTime date,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDepart
              ? const [Color(0xFF0B2447), Color(0xFF19376D)]
              : const [Color(0xFF065F46), Color(0xFF047857)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isDepart ? Icons.flight_takeoff : Icons.flight_land,
                      size: 13,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        isDepart ? 'DEPARTURE FLIGHT' : 'RETURN FLIGHT',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.85),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '$from → $to',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              DateFormat('d MMM, E').format(date),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Shared flight card used in One-Way, Domestic RT, Mix & Match Columns, and Multi-City.
  Widget _buildFlightOptionCard({
    required Flight flight,
    required bool isSelectable,
    required bool isSelected,
    required int totalTravelers,
    required VoidCallback onSelect,
  }) {
    final isExpanded = _expandedDetails.contains(flight.flightId);
    final stopLabel = flight.stops == 0
        ? 'Non-Stop'
        : (flight.via.trim().isNotEmpty
            ? '${flight.stops} Stop, Via ${flight.via.trim()}'
            : '${flight.stops} Stop${flight.stops > 1 ? 's' : ''}');

    final fareSubLabel = flight.isTotalGroupFare
        ? (totalTravelers > 1
            ? 'total for $totalTravelers travelers'
            : 'total fare')
        : 'per traveler';

    return GestureDetector(
      onTap: isSelectable ? onSelect : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0F9FF) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? const Color(0xFF2563EB) : AppColors.border,
            width: isSelected ? 1.8 : 1,
          ),
          boxShadow: const [
            BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (isSelectable) ...[
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF2563EB)
                            : AppColors.textMuted,
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? Center(
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 8),
                ],
                _buildAirlineBadge(flight.airlineLogo, flight.airlineCode),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        flight.airlineName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0D3470),
                        ),
                      ),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              flight.flightNumber,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          if (flight.seatsLeft != null && flight.seatsLeft! > 0) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.chair, size: 11, color: AppColors.error),
                            const SizedBox(width: 2),
                            Text(
                              '${flight.seatsLeft} Left',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 116),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          _currency.format(flight.price.round()),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      Text(
                        fareSubLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildDashedLine(),
            const SizedBox(height: 10),
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      flight.departureTime,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      flight.fromCode,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(
                      children: [
                        Text(
                          flight.duration,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Divider(height: 6, color: Color(0xFFCBD5E1)),
                        Text(
                          stopLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: flight.stops == 0
                                ? AppColors.success
                                : const Color(0xFFD97706),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      flight.arrivalTime,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    RichText(
                      text: TextSpan(
                        text: flight.toCode,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                        children: [
                          if (flight.isNextDay)
                            const TextSpan(
                              text: ' (+1d)',
                              style: TextStyle(
                                color: Color(0xFFD97706),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    flight.isRefundable
                        ? 'R • Refundable'
                        : 'NR • Non-Refundable',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: flight.isRefundable
                          ? AppColors.success
                          : const Color(0xFFEA580C),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: () {
                    setState(() {
                      if (isExpanded) {
                        _expandedDetails.remove(flight.flightId);
                      } else {
                        _expandedDetails.add(flight.flightId);
                      }
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Text(
                      isExpanded ? '- Details' : '+ Details',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                ),
                if (!isSelectable) ...[
                  const SizedBox(width: 6),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(7),
                      ),
                      elevation: 0,
                    ),
                    onPressed: onSelect,
                    child: const Text(
                      'Book Now',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (isExpanded) _buildExpandedLegInfo(flight),
          ],
        ),
      ),
    );
  }

  Widget _buildAirlineBadge(String logoUrl, String code) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: logoUrl.trim().isNotEmpty
          ? Image.network(
              logoUrl,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => _airlineCodeFallback(code),
            )
          : _airlineCodeFallback(code),
    );
  }

  Widget _airlineCodeFallback(String code) {
    return Container(
      color: const Color(0xFF0D3470),
      alignment: Alignment.center,
      child: Text(
        code.isNotEmpty ? code : 'FL',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildExpandedLegInfo(Flight flight) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.luggage_outlined, size: 15, color: Color(0xFF0D3470)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Check-in: ${flight.displayBaggage} • Cabin: ${flight.cabinBaggage}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Aircraft: ${flight.aircraftType} • ${flight.cabinClass}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              InkWell(
                onTap: () => _showFareRules(flight),
                child: const Text(
                  'Fare Rules ›',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoundTripStickyBar(Flight onwardFlight, Flight returnFlight) {
    final grandTotal =
        _legTotalFare(onwardFlight) + _legTotalFare(returnFlight);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border, width: 1.5)),
        boxShadow: [
          BoxShadow(
            color: Color(0x2E000000),
            blurRadius: 20,
            offset: Offset(0, -6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _stickySectorRecap(
                  tag: 'DEPART',
                  tagBg: const Color(0xFFEFF6FF),
                  tagColor: const Color(0xFF2563EB),
                  flight: onwardFlight,
                ),
              ),
              Container(
                height: 22,
                width: 1,
                color: AppColors.border,
                margin: const EdgeInsets.symmetric(horizontal: 6),
              ),
              Expanded(
                child: _stickySectorRecap(
                  tag: 'RETURN',
                  tagBg: const Color(0xFFF0FDF4),
                  tagColor: const Color(0xFF16A34A),
                  flight: returnFlight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL ROUND TRIP',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _currency.format(grandTotal.round()),
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => _showFareRules(onwardFlight),
                      child: const Text(
                        'Flight Details',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2563EB),
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFEA580C)),
                  foregroundColor: const Color(0xFFEA580C),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                onPressed: () => _showFareRules(onwardFlight),
                child: const Text(
                  'VIEW FARE',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 6),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  elevation: 0,
                ),
                onPressed: () => _onProceedToBooking(
                  onwardFlight: onwardFlight,
                  returnFlight: returnFlight,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Text(
                      'Continue',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward, size: 13),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stickySectorRecap({
    required String tag,
    required Color tagBg,
    required Color tagColor,
    required Flight flight,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: tagBg,
            border: Border.all(color: tagColor, width: 1),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text(
            tag,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              color: tagColor,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${flight.airlineName} ${flight.flightNumber}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                '${flight.departureTime} - ${flight.arrivalTime} (${flight.fromCode}→${flight.toCode})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 9.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openModifySearchModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        var sheetTripType = _currTripType;
        var sheetFrom = _currFrom;
        var sheetTo = _currTo;
        var sheetDeptDate = _currDeptDate;
        var sheetReturnDate =
            _currReturnDate ?? _currDeptDate.add(const Duration(days: 7));
        var sheetAdults = _currAdults;
        var sheetChildren = _currChildren;
        var sheetInfants = _currInfants;
        var sheetCabin = _currCabinClass;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.all(20),
              child: ListView(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Modify Search',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0D3470),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 8),

                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('One Way')),
                          selected: sheetTripType == 'oneway',
                          onSelected: (_) =>
                              setModalState(() => sheetTripType = 'oneway'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Round Trip')),
                          selected: sheetTripType == 'roundtrip',
                          onSelected: (_) =>
                              setModalState(() => sheetTripType = 'roundtrip'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  _modalFieldBox(
                    label: 'FROM',
                    title: '${sheetFrom.city} (${sheetFrom.code})',
                    subtitle: sheetFrom.airport,
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => AirportPickerSheet(
                          title: 'Select Departure City',
                          onSelected: (ap) => setModalState(() => sheetFrom = ap),
                        ),
                      );
                    },
                  ),
                  Center(
                    child: IconButton(
                      icon: const Icon(Icons.swap_vert, color: Color(0xFF0D3470)),
                      onPressed: () {
                        setModalState(() {
                          final tmp = sheetFrom;
                          sheetFrom = sheetTo;
                          sheetTo = tmp;
                        });
                      },
                    ),
                  ),
                  _modalFieldBox(
                    label: 'TO',
                    title: '${sheetTo.city} (${sheetTo.code})',
                    subtitle: sheetTo.airport,
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => AirportPickerSheet(
                          title: 'Select Arrival City',
                          onSelected: (ap) => setModalState(() => sheetTo = ap),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: _modalFieldBox(
                          label: 'DEPARTURE',
                          title: DateFormat('d MMM yyyy').format(sheetDeptDate),
                          subtitle: DateFormat('EEEE').format(sheetDeptDate),
                          onTap: () async {
                            final d = await showDatePicker(
                              context: context,
                              initialDate: sheetDeptDate,
                              firstDate: DateTime.now(),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 365)),
                            );
                            if (d != null) {
                              setModalState(() {
                                sheetDeptDate = d;
                                if (sheetReturnDate.isBefore(d)) {
                                  sheetReturnDate =
                                      d.add(const Duration(days: 3));
                                }
                              });
                            }
                          },
                        ),
                      ),
                      if (sheetTripType == 'roundtrip') ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: _modalFieldBox(
                            label: 'RETURN',
                            title:
                                DateFormat('d MMM yyyy').format(sheetReturnDate),
                            subtitle: DateFormat('EEEE').format(sheetReturnDate),
                            onTap: () async {
                              final d = await showDatePicker(
                                context: context,
                                initialDate: sheetReturnDate,
                                firstDate: sheetDeptDate,
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 365)),
                              );
                              if (d != null) {
                                setModalState(() => sheetReturnDate = d);
                              }
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),

                  _paxStepperRow(
                    label: 'Adults (12+ yrs)',
                    value: sheetAdults,
                    min: 1,
                    max: 9,
                    onChanged: (v) => setModalState(() {
                      sheetAdults = v;
                      if (sheetInfants > sheetAdults) {
                        sheetInfants = sheetAdults;
                      }
                    }),
                  ),
                  const SizedBox(height: 8),
                  _paxStepperRow(
                    label: 'Children (2-11 yrs)',
                    value: sheetChildren,
                    min: 0,
                    max: 6,
                    onChanged: (v) => setModalState(() => sheetChildren = v),
                  ),
                  const SizedBox(height: 8),
                  _paxStepperRow(
                    label: 'Infants (<2 yrs)',
                    value: sheetInfants,
                    min: 0,
                    max: sheetAdults,
                    onChanged: (v) => setModalState(() => sheetInfants = v),
                  ),
                  const SizedBox(height: 14),

                  const Text(
                    'Cabin Class',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      'Economy',
                      'Premium Economy',
                      'Business',
                      'First',
                    ].map((cabin) {
                      return ChoiceChip(
                        label: Text(cabin),
                        selected: sheetCabin == cabin,
                        onSelected: (_) => setModalState(() => sheetCabin = cabin),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _currTripType = sheetTripType;
                          _currFrom = sheetFrom;
                          _currTo = sheetTo;
                          _currDeptDate = sheetDeptDate;
                          _currReturnDate =
                              sheetTripType == 'roundtrip' ? sheetReturnDate : null;
                          _currAdults = sheetAdults;
                          _currChildren = sheetChildren;
                          _currInfants = sheetInfants;
                          _currCabinClass = sheetCabin;
                          _selectedOnwardId = null;
                          _selectedReturnId = null;
                          _activeSectorTab = 0;
                          _intlMode = 0;
                          _filters = const FlightFilterOptions();
                          _expandedDetails.clear();
                        });
                        _executeSearch();
                      },
                      child: const Text(
                        'SEARCH FLIGHTS',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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

  Widget _modalFieldBox({
    required String label,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFCBD5E1)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _paxStepperRow({
    required String label,
    required int value,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFCBD5E1)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, size: 22),
                onPressed: value > min ? () => onChanged(value - 1) : null,
              ),
              SizedBox(
                width: 24,
                child: Text(
                  '$value',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, size: 22),
                onPressed: value < max ? () => onChanged(value + 1) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openFilterDrawer(FlightFilterCatalog catalog) async {
    final updated = await showVoyogoFilterDrawer(
      context: context,
      initialOptions: _filters,
      catalog: catalog,
      fromCode: _currFrom.code,
      toCode: _currTo.code,
    );
    if (updated != null && mounted) {
      setState(() => _filters = updated);
    }
  }

  Widget _buildDashedLine() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxWidth = constraints.constrainWidth();
        const dashWidth = 5.0;
        const dashHeight = 1.0;
        final dashCount = math.max(1, (boxWidth / (2 * dashWidth)).floor());
        return Flex(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          direction: Axis.horizontal,
          children: List.generate(dashCount, (_) {
            return const SizedBox(
              width: dashWidth,
              height: dashHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Color(0xFFCBD5E1)),
              ),
            );
          }),
        );
      },
    );
  }
}
