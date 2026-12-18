import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/widgets/voyogo_header.dart';
import '../models/hotel.dart';
import '../providers/hotel_provider.dart';
import 'destination_picker_sheet.dart';
import 'hotel_map_screen.dart';

class HotelResultsScreen extends ConsumerStatefulWidget {
  final String city;
  final DateTime checkin;
  final DateTime checkout;
  final int rooms;
  final int adults;
  final int children;

  const HotelResultsScreen({
    super.key,
    required this.city,
    required this.checkin,
    required this.checkout,
    required this.rooms,
    required this.adults,
    required this.children,
  });

  @override
  ConsumerState<HotelResultsScreen> createState() => _HotelResultsScreenState();
}

class _HotelResultsScreenState extends ConsumerState<HotelResultsScreen> {
  late String _currCity;
  late DateTime _currCheckin;
  late DateTime _currCheckout;
  late int _currRooms;
  late int _currAdults;
  late int _currChildren;

  // Sorting & Filtering
  String _selectedSort = 'featured'; // featured, cheapest, rating
  String _hotelNameQuery = '';
  final Set<String> _popularFilters = {}; // voyogo_choice, free_cancel, breakfast, wifi
  double? _minGuestRating; // null, 4.5, 4.0, 3.5
  final Set<int> _selectedStars = {}; // 5, 4, 3, 2, 1
  final Set<String> _selectedPriceRanges = {}; // upto_7000, 7000_12000, 12000_28000, 28000_plus
  final Set<String> _selectedAmenities = {}; // Parking, Safe Deposit Box, Breakfast, Currency Exchange, Transportation
  final Set<String> _selectedChains = {}; // Independent Hotels, Atour, Hilton Worldwide, IHG
  final Set<String> _selectedPropertyTypes = {}; // Hotel
  bool _showMapView = false;
  int _mapSelectedIndex = 0;

  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _currCity = widget.city;
    _currCheckin = widget.checkin;
    _currCheckout = widget.checkout;
    _currRooms = widget.rooms;
    _currAdults = widget.adults;
    _currChildren = widget.children;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _executeSearch();
    });
  }

  void _executeSearch() {
    ref.read(hotelProvider.notifier).searchHotels(
      city: _currCity,
      checkin: DateFormat('yyyy-MM-dd').format(_currCheckin),
      checkout: DateFormat('yyyy-MM-dd').format(_currCheckout),
      rooms: _currRooms,
      adults: _currAdults,
      children: _currChildren,
    );
  }

  List<Hotel> _applyFiltersAndSort(List<Hotel> list) {
    var result = List<Hotel>.from(list);

    if (_hotelNameQuery.trim().isNotEmpty) {
      final q = _hotelNameQuery.trim().toLowerCase();
      result = result.where((h) => h.name.toLowerCase().contains(q)).toList();
    }

    if (_popularFilters.contains('voyogo_choice')) {
      result = result.where((h) => h.guestRating >= 4.2 || h.starRating >= 4).toList();
    }
    if (_popularFilters.contains('free_cancel')) {
      result = result.where((h) => h.hasFreeCancel).toList();
    }
    if (_popularFilters.contains('breakfast')) {
      result = result.where((h) =>
        h.hasFreeBreakfast ||
        h.amenities.any((a) => a.toLowerCase().contains('breakfast'))).toList();
    }
    if (_popularFilters.contains('wifi')) {
      result = result.where((h) =>
        h.amenities.any((a) => a.toLowerCase().contains('wifi') || a.toLowerCase().contains('wi-fi'))).toList();
    }

    if (_minGuestRating != null) {
      result = result.where((h) => h.guestRating >= _minGuestRating!).toList();
    }

    if (_selectedStars.isNotEmpty) {
      result = result.where((h) => _selectedStars.contains(h.starRating)).toList();
    }

    if (_selectedPriceRanges.isNotEmpty) {
      result = result.where((h) {
        final p = h.pricePerNight;
        return _selectedPriceRanges.any((r) {
          if (r == 'upto_7000') return p <= 7000;
          if (r == '7000_12000') return p > 7000 && p <= 12000;
          if (r == '12000_28000') return p > 12000 && p <= 28000;
          if (r == '28000_plus') return p > 28000;
          return false;
        });
      }).toList();
    }

    if (_selectedAmenities.isNotEmpty) {
      result = result.where((h) {
        return _selectedAmenities.every((am) =>
          h.amenities.any((a) => a.toLowerCase().contains(am.toLowerCase())));
      }).toList();
    }

    if (_selectedChains.isNotEmpty) {
      result = result.where((h) {
        final nameLower = h.name.toLowerCase();
        return _selectedChains.any((c) {
          if (c == 'Independent Hotels') return true;
          return nameLower.contains(c.toLowerCase().split(' ').first);
        });
      }).toList();
    }

    if (_selectedSort == 'cheapest') {
      result.sort((a, b) => a.pricePerNight.compareTo(b.pricePerNight));
    } else if (_selectedSort == 'rating') {
      result.sort((a, b) => b.guestRating.compareTo(a.guestRating));
    } else {
      result.sort((a, b) => (b.guestRating * 100 + b.reviewCount).compareTo(a.guestRating * 100 + a.reviewCount));
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(hotelProvider);
    final hotels = _applyFiltersAndSort(searchState.hotels);
    final nights = _currCheckout.difference(_currCheckin).inDays;
    final totalGuests = _currAdults + _currChildren;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Column(
        children: [
          const VoyogoHeader(
            showBackButton: true,
          ),

          // 3. Scrollable Results List
          Expanded(
              child: searchState.isLoading
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: Color(0xFF0D3470)),
                          SizedBox(height: 16),
                          Text('Searching live hotels across all providers...', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )
                  : searchState.error != null && hotels.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.error_outline, size: 48, color: Color(0xFFEF4444)),
                                const SizedBox(height: 12),
                                Text(searchState.error!, textAlign: TextAlign.center),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0D3470)),
                                  onPressed: _executeSearch,
                                  child: const Text('Retry Search', style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.all(12),
                          children: [
                            // Modify Search Card (Matching .top-modify-card)
                            _buildModifySearchCard(nights, totalGuests),

                            const SizedBox(height: 12),

                            // Filter & Sort Trigger Bar (Matching .mobile-filter-bar-wrap)
                            _buildFiltersSortTrigger(),

                            const SizedBox(height: 14),

                            // Hotel Cards List or Inline Map View
                            if (hotels.isEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(vertical: 40),
                                alignment: Alignment.center,
                                child: const Text('No hotels match the current filter criteria.', style: TextStyle(color: Color(0xFF64748B))),
                              )
                            else ...[
                              if (_showMapView) ...[
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton.icon(
                                    style: TextButton.styleFrom(
                                      backgroundColor: const Color(0xFFEFF6FF),
                                      foregroundColor: const Color(0xFF1D4ED8),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                    onPressed: () => setState(() => _showMapView = false),
                                    icon: const Icon(Icons.arrow_back, size: 16),
                                    label: const Text('Back to List view', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              ...hotels.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final h = entry.value;
                                final isSelected = (_showMapView && _mapSelectedIndex == idx);
                                return Column(
                                  key: ValueKey('hotel_item_$idx'),
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    _buildHotelCard(
                                      h,
                                      nights,
                                      isSelectedOnMap: isSelected,
                                      onTapCard: () {
                                        setState(() {
                                          _mapSelectedIndex = idx;
                                          _showMapView = true;
                                        });
                                      },
                                    ),
                                    if (isSelected) ...[
                                      SizedBox(
                                        height: 340,
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: Stack(
                                            children: [
                                              HotelMapScreen(
                                                hotels: hotels,
                                                city: _currCity,
                                                checkin: _currCheckin,
                                                checkout: _currCheckout,
                                                rooms: _currRooms,
                                                adults: _currAdults,
                                                children: _currChildren,
                                                inlineMode: true,
                                                selectedIndex: _mapSelectedIndex,
                                                onHotelSelected: (i) => setState(() => _mapSelectedIndex = i),
                                                onCloseInline: () => setState(() => _showMapView = false),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                    ],
                                  ],
                                );
                              }),
                            ],
                          ],
                        ),
            ),
          ],
        ),
    );
  }



  // ===========================================================================
  // 3. MODIFY SEARCH CARD
  // ===========================================================================
  Widget _buildModifySearchCard(int nights, int totalGuests) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 3))],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left: City & Dates
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('CITY / DESTINATION', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5)),
                    const SizedBox(height: 2),
                    Text(_currCity, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0D3470))),

                    const SizedBox(height: 14),

                    const Text('CHECK-IN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5)),
                    const SizedBox(height: 2),
                    Text(DateFormat("d MMM''yy").format(_currCheckin), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0D3470))),
                    Text(DateFormat('EEEE').format(_currCheckin), style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),

                    const SizedBox(height: 14),

                    const Text('ROOMS & GUESTS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5)),
                    const SizedBox(height: 2),
                    Text('${_currRooms.toString().padLeft(2, '0')} Room, ${totalGuests.toString().padLeft(2, '0')} Guest${totalGuests > 1 ? 's' : ''}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0D3470))),
                  ],
                ),
              ),

              const SizedBox(width: 16),

              // Right: Check-out
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 22),
                    const SizedBox(height: 14),

                    const Text('CHECK-OUT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5)),
                    const SizedBox(height: 2),
                    Text(DateFormat("d MMM''yy").format(_currCheckout), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0D3470))),
                    Text('${DateFormat('EEEE').format(_currCheckout)} ($nights Night${nights > 1 ? 's' : ''})', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Red "MODIFY SEARCH 🔍" Button
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
              icon: const Text('MODIFY SEARCH', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
              label: const Icon(Icons.search, size: 18),
              onPressed: _openModifyHotelSearchModal,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4. FILTERS & SORT TRIGGER BUTTON
  // ===========================================================================
  void _openMapView(List<Hotel> hotels) {
    setState(() {
      _showMapView = !_showMapView;
      _mapSelectedIndex = 0;
    });
  }

  Widget _buildFiltersSortTrigger() {
    int activeFilterCount = 0;
    if (_hotelNameQuery.trim().isNotEmpty) activeFilterCount++;
    activeFilterCount += _popularFilters.length;
    if (_minGuestRating != null) activeFilterCount++;
    activeFilterCount += _selectedStars.length;
    activeFilterCount += _selectedPriceRanges.length;
    activeFilterCount += _selectedAmenities.length;
    activeFilterCount += _selectedChains.length;
    activeFilterCount += _selectedPropertyTypes.length;
    if (_selectedSort != 'featured') activeFilterCount++;

    final hotels = _applyFiltersAndSort(ref.read(hotelProvider).hotels);

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF003B95),
              side: const BorderSide(color: Color(0xFF003B95), width: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.tune, size: 17, color: Color(0xFF003B95)),
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Filters & Sort', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF003B95))),
                if (activeFilterCount > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: const Color(0xFFEF4444), borderRadius: BorderRadius.circular(12)),
                    child: Text('$activeFilterCount', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ],
            ),
            onPressed: _openFilterDrawer,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              backgroundColor: _showMapView ? const Color(0xFF16A34A) : Colors.white,
              foregroundColor: _showMapView ? Colors.white : const Color(0xFF16A34A),
              side: const BorderSide(color: Color(0xFF16A34A), width: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: Icon(Icons.map_outlined, size: 17, color: _showMapView ? Colors.white : const Color(0xFF16A34A)),
            label: Text(
              _showMapView ? 'Hide Map' : 'See Map View',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _showMapView ? Colors.white : const Color(0xFF16A34A)),
            ),
            onPressed: hotels.isEmpty ? null : () => _openMapView(hotels),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 5. HOTEL CARD (Matching .hotel-card-main on Mobile)
  // ===========================================================================
  Widget _buildHotelCard(
    Hotel hotel,
    int nights, {
    bool isSelectedOnMap = false,
    VoidCallback? onTapCard,
  }) {
    final taxes = hotel.pricePerNight * 0.12;

    return InkWell(
      onTap: onTapCard,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: isSelectedOnMap ? const Color(0xFFFFFAFB) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelectedOnMap ? const Color(0xFFEF4444) : const Color(0xFFE2E8F0),
            width: isSelectedOnMap ? 2 : 1,
          ),
          boxShadow: [
            if (isSelectedOnMap)
              const BoxShadow(color: Color(0x33EF4444), blurRadius: 12, offset: Offset(0, 4))
            else
              const BoxShadow(color: Color(0x0C000000), blurRadius: 10, offset: Offset(0, 3)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Image Box with Gallery Tag & Rating
          GestureDetector(
            onTap: () => _showPhotoGallery(context, hotel),
            child: Stack(
              children: [
                SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: CachedNetworkImage(
                    imageUrl: hotel.thumbnailImage,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: const Color(0xFFE2E8F0)),
                    errorWidget: (_, __, ___) => Container(
                      color: const Color(0xFFE2E8F0),
                      child: const Icon(Icons.hotel, size: 48, color: Color(0xFF94A3B8)),
                    ),
                  ),
                ),
                // Gallery Tag Badge
                Positioned(
                  bottom: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xCC0F172A),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.photo_library, size: 12, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          '${hotel.images.isNotEmpty ? hotel.images.length : 1} Photos',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              // Rating Badge
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D3470),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.star, size: 12, color: Color(0xFFF59E0B)),
                      const SizedBox(width: 4),
                      Text('${hotel.guestRating} / 5', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          ),

          // Details Area
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title and Star Rating
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        hotel.name,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF09204B)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      children: List.generate(
                        hotel.starRating,
                        (_) => const Icon(Icons.star, color: Color(0xFFF59E0B), size: 15),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                // Location with Pin
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 14, color: Color(0xFF0284C7)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        hotel.address,
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Key Amenities Chips
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: hotel.amenities.take(4).map((a) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(a, style: const TextStyle(fontSize: 11, color: Color(0xFF334155), fontWeight: FontWeight.w600)),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 10),

                // Refundable status
                if (hotel.hasFreeCancel)
                  Row(
                    children: const [
                      Icon(Icons.check_circle, size: 13, color: Color(0xFF16A34A)),
                      SizedBox(width: 4),
                      Text('Free Cancellation Available', style: TextStyle(fontSize: 11.5, color: Color(0xFF16A34A), fontWeight: FontWeight.bold)),
                    ],
                  ),
              ],
            ),
          ),

          // Dashed Divider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: _buildDashedLine(),
          ),

          // Pricing & Action Row
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currency.format(hotel.pricePerNight * 1.25),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), decoration: TextDecoration.lineThrough),
                    ),
                    Text(
                      _currency.format(hotel.pricePerNight),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                    ),
                    Text(
                      'per night • + ${_currency.format(taxes)} taxes',
                      style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D3470),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    final hotelState = ref.read(hotelProvider);
                    context.push('/hotels/detail', extra: {
                      'hotel': hotel,
                      'checkin': _currCheckin,
                      'checkout': _currCheckout,
                      'rooms': _currRooms,
                      'adults': _currAdults,
                      'children': _currChildren,
                      'searchId': hotelState.searchId,
                      'searchTracingKey': hotelState.searchTracingKey,
                      'city': _currCity,
                    });
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Text('View Rooms', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward, size: 14),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

  // ===========================================================================
  // 6. MODIFY HOTEL SEARCH MODAL
  // ===========================================================================
  void _openModifyHotelSearchModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        String sheetCity = _currCity;
        DateTime sheetCheckin = _currCheckin;
        DateTime sheetCheckout = _currCheckout;
        int sheetRooms = _currRooms;
        int sheetAdults = _currAdults;

        return StatefulBuilder(
          builder: (context, setModalState) {
            final nights = sheetCheckout.difference(sheetCheckin).inDays;
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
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
                      const Text('Modify Hotel Search', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D3470))),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 12),

                  // Destination
                  const Text('CITY / DESTINATION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                  const SizedBox(height: 4),
                  InkWell(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => DestinationPickerSheet(
                          onSelected: (item) {
                            setModalState(() {
                              sheetCity = item['label'] ?? item['city'] ?? sheetCity;
                            });
                          },
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(border: Border.all(color: const Color(0xFFCBD5E1)), borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          const Icon(Icons.location_city, color: Color(0xFF0D3470), size: 18),
                          const SizedBox(width: 8),
                          Text(sheetCity, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Dates
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final d = await showDatePicker(
                              context: context,
                              initialDate: sheetCheckin,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (d != null) {
                              setModalState(() {
                                sheetCheckin = d;
                                if (!sheetCheckout.isAfter(sheetCheckin)) {
                                  sheetCheckout = sheetCheckin.add(const Duration(days: 2));
                                }
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(border: Border.all(color: const Color(0xFFCBD5E1)), borderRadius: BorderRadius.circular(8)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('CHECK-IN', style: TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                                Text(DateFormat('d MMM yyyy').format(sheetCheckin), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final d = await showDatePicker(
                              context: context,
                              initialDate: sheetCheckout,
                              firstDate: sheetCheckin.add(const Duration(days: 1)),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (d != null) setModalState(() => sheetCheckout = d);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(border: Border.all(color: const Color(0xFFCBD5E1)), borderRadius: BorderRadius.circular(8)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('CHECK-OUT ($nights N)', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                                Text(DateFormat('d MMM yyyy').format(sheetCheckout), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Rooms & Adults
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(border: Border.all(color: const Color(0xFFCBD5E1)), borderRadius: BorderRadius.circular(8)),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Rooms:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline, size: 20),
                                    onPressed: sheetRooms > 1 ? () => setModalState(() => sheetRooms--) : null,
                                  ),
                                  Text('$sheetRooms', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline, size: 20),
                                    onPressed: sheetRooms < 5 ? () => setModalState(() => sheetRooms++) : null,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(border: Border.all(color: const Color(0xFFCBD5E1)), borderRadius: BorderRadius.circular(8)),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Guests:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline, size: 20),
                                    onPressed: sheetAdults > 1 ? () => setModalState(() => sheetAdults--) : null,
                                  ),
                                  Text('$sheetAdults', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline, size: 20),
                                    onPressed: sheetAdults < 10 ? () => setModalState(() => sheetAdults++) : null,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Search Hotels CTA
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF68B628),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _currCity = sheetCity;
                          _currCheckin = sheetCheckin;
                          _currCheckout = sheetCheckout;
                          _currRooms = sheetRooms;
                          _currAdults = sheetAdults;
                        });
                        _executeSearch();
                      },
                      child: const Text('SEARCH HOTELS', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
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

  // ===========================================================================
  // 7. FILTERS & SORT DRAWER (Matching .hotel-filter-sidebar)
  // ===========================================================================
  void _openFilterDrawer() {
    final allHotels = ref.read(hotelProvider).hotels;
    final nameController = TextEditingController(text: _hotelNameQuery);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        String tempSort = _selectedSort;
        String tempName = _hotelNameQuery;
        Set<String> tempPopular = Set.from(_popularFilters);
        double? tempMinRating = _minGuestRating;
        Set<int> tempStars = Set.from(_selectedStars);
        Set<String> tempPriceRanges = Set.from(_selectedPriceRanges);
        Set<String> tempAmenities = Set.from(_selectedAmenities);
        Set<String> tempChains = Set.from(_selectedChains);
        Set<String> tempPropertyTypes = Set.from(_selectedPropertyTypes);

        return StatefulBuilder(
          builder: (context, setDrawerState) {
            Widget sortButton(String key, String label, IconData icon) {
              final selected = tempSort == key;
              return Expanded(
                child: InkWell(
                  onTap: () => setDrawerState(() => tempSort = key),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFF003B95) : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: selected ? const Color(0xFF003B95) : const Color(0xFFCBD5E1)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 18, color: selected ? Colors.white : const Color(0xFF334155)),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            Widget checkRow({
              required bool checked,
              required Widget title,
              Widget? trailing,
              required VoidCallback onTap,
            }) {
              return InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Checkbox(
                          value: checked,
                          activeColor: const Color(0xFF003B95),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          onChanged: (_) => onTap(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: title),
                      if (trailing != null) trailing,
                    ],
                  ),
                ),
              );
            }

            void resetAll() {
              setDrawerState(() {
                tempSort = 'featured';
                tempName = '';
                nameController.clear();
                tempPopular.clear();
                tempMinRating = null;
                tempStars.clear();
                tempPriceRanges.clear();
                tempAmenities.clear();
                tempChains.clear();
                tempPropertyTypes.clear();
              });
            }

            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    decoration: const BoxDecoration(
                      color: Color(0xFF061633),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.tune, color: Color(0xFF78B722), size: 18),
                            SizedBox(width: 8),
                            Text('Filters & Sort', style: TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w800)),
                          ],
                        ),
                        Row(
                          children: [
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                backgroundColor: Colors.white.withOpacity(0.12),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              ),
                              onPressed: resetAll,
                              icon: const Icon(Icons.refresh, color: Colors.white, size: 14),
                              label: const Text('Reset All', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close, color: Colors.white, size: 22),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.sort, size: 16, color: Color(0xFF003B95)),
                              SizedBox(width: 6),
                              Text('Sort By', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              sortButton('featured', 'Featured', Icons.thumb_up_alt_outlined),
                              const SizedBox(width: 8),
                              sortButton('cheapest', 'Cheapest', Icons.account_balance_wallet_outlined),
                              const SizedBox(width: 8),
                              sortButton('rating', 'Rating', Icons.star_outline),
                            ],
                          ),
                          const SizedBox(height: 16),
                          InkWell(
                            onTap: () {
                              Navigator.pop(context);
                              final filtered = _applyFiltersAndSort(allHotels);
                              if (filtered.isNotEmpty) _openMapView(filtered);
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFE0F2FE), Color(0xFFDCFCE7)],
                                ),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFBAE6FD)),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.location_on, color: Color(0xFFDC2626), size: 22),
                                  SizedBox(width: 8),
                                  Text(
                                    'SEE MAP VIEW',
                                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF071A36), letterSpacing: 0.4),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text('HOTEL NAME', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A), letterSpacing: 0.4)),
                          const SizedBox(height: 8),
                          TextField(
                            controller: nameController,
                            onChanged: (v) => tempName = v,
                            decoration: InputDecoration(
                              hintText: 'Search by hotel name',
                              hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
                              prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF94A3B8)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Divider(height: 1, color: Color(0xFFE2E8F0)),
                          const SizedBox(height: 14),
                          const Text('POPULAR FILTER', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A), letterSpacing: 0.4)),
                          const SizedBox(height: 6),
                          ...[
                            ('voyogo_choice', 'Voyogo Choice'),
                            ('free_cancel', 'Free Cancellation'),
                            ('breakfast', 'Breakfast Available'),
                            ('wifi', 'Wifi'),
                          ].map((item) {
                            final key = item.$1;
                            final label = item.$2;
                            return checkRow(
                              checked: tempPopular.contains(key),
                              title: Text(label, style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B))),
                              onTap: () {
                                setDrawerState(() {
                                  if (tempPopular.contains(key)) {
                                    tempPopular.remove(key);
                                  } else {
                                    tempPopular.add(key);
                                  }
                                });
                              },
                            );
                          }),
                          const SizedBox(height: 14),
                          const Divider(height: 1, color: Color(0xFFE2E8F0)),
                          const SizedBox(height: 14),
                          const Text('CUSTOMER RATINGS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A), letterSpacing: 0.4)),
                          const SizedBox(height: 6),
                          ...[
                            (4.5, '4.5 & Above', 'Excellent'),
                            (4.0, '4 & Above', 'Very Good'),
                            (3.5, '3.5 & Above', 'Good'),
                          ].map((item) {
                            final val = item.$1;
                            return checkRow(
                              checked: tempMinRating == val,
                              title: RichText(
                                text: TextSpan(
                                  style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                                  children: [
                                    TextSpan(text: '\${item.\$2}  '),
                                    TextSpan(text: item.$3, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                              onTap: () {
                                setDrawerState(() {
                                  tempMinRating = tempMinRating == val ? null : val;
                                });
                              },
                            );
                          }),
                          const SizedBox(height: 14),
                          const Divider(height: 1, color: Color(0xFFE2E8F0)),
                          const SizedBox(height: 14),
                          const Text('STAR RATING', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A), letterSpacing: 0.4)),
                          const SizedBox(height: 6),
                          ...[5, 4, 3, 2, 1].map((star) {
                            final count = allHotels.where((h) => h.starRating == star).length;
                            return checkRow(
                              checked: tempStars.contains(star),
                              title: Row(
                                children: List.generate(5, (i) {
                                  return Icon(
                                    i < star ? Icons.star : Icons.star_border,
                                    size: 16,
                                    color: const Color(0xFFF59E0B),
                                  );
                                }),
                              ),
                              trailing: Text('(\$count)', style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
                              onTap: () {
                                setDrawerState(() {
                                  if (tempStars.contains(star)) {
                                    tempStars.remove(star);
                                  } else {
                                    tempStars.add(star);
                                  }
                                });
                              },
                            );
                          }),

                          const SizedBox(height: 14),
                          const Divider(height: 1, color: Color(0xFFE2E8F0)),
                          const SizedBox(height: 14),
                          const Text('PRICE RANGE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A), letterSpacing: 0.4)),
                          const SizedBox(height: 6),
                          ...[
                            ('upto_7000', 'Upto ₹ 7000'),
                            ('7000_12000', '₹ 7000 to ₹ 12000'),
                            ('12000_28000', '₹ 12000 to ₹ 28000'),
                            ('28000_plus', '₹ 28000 & More'),
                          ].map((item) {
                            final key = item.$1;
                            final label = item.$2;
                            return checkRow(
                              checked: tempPriceRanges.contains(key),
                              title: Text(label, style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B))),
                              onTap: () {
                                setDrawerState(() {
                                  if (tempPriceRanges.contains(key)) {
                                    tempPriceRanges.remove(key);
                                  } else {
                                    tempPriceRanges.add(key);
                                  }
                                });
                              },
                            );
                          }),

                          const SizedBox(height: 14),
                          const Divider(height: 1, color: Color(0xFFE2E8F0)),
                          const SizedBox(height: 14),
                          const Text('AMENITIES', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A), letterSpacing: 0.4)),
                          const SizedBox(height: 6),
                          ...['Parking', 'Safe Deposit Box', 'Breakfast', 'Currency Exchange', 'Transportation', 'Swimming Pool', 'Gym', 'Spa'].map((am) {
                            return checkRow(
                              checked: tempAmenities.contains(am),
                              title: Text(am, style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B))),
                              onTap: () {
                                setDrawerState(() {
                                  if (tempAmenities.contains(am)) {
                                    tempAmenities.remove(am);
                                  } else {
                                    tempAmenities.add(am);
                                  }
                                });
                              },
                            );
                          }),

                          const SizedBox(height: 14),
                          const Divider(height: 1, color: Color(0xFFE2E8F0)),
                          const SizedBox(height: 14),
                          const Text('CHAIN PROPERTIES', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A), letterSpacing: 0.4)),
                          const SizedBox(height: 6),
                          ...['Independent Hotels', 'Atour', 'Hilton Worldwide', 'IHG'].map((chain) {
                            return checkRow(
                              checked: tempChains.contains(chain),
                              title: Text(chain, style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B))),
                              onTap: () {
                                setDrawerState(() {
                                  if (tempChains.contains(chain)) {
                                    tempChains.remove(chain);
                                  } else {
                                    tempChains.add(chain);
                                  }
                                });
                              },
                            );
                          }),

                          const SizedBox(height: 14),
                          const Divider(height: 1, color: Color(0xFFE2E8F0)),
                          const SizedBox(height: 14),
                          const Text('PROPERTY TYPE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A), letterSpacing: 0.4)),
                          const SizedBox(height: 6),
                          ...['Hotel', 'Resort', 'Villa', 'Apartment'].map((ptype) {
                            return checkRow(
                              checked: tempPropertyTypes.contains(ptype),
                              title: Text(ptype, style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B))),
                              onTap: () {
                                setDrawerState(() {
                                  if (tempPropertyTypes.contains(ptype)) {
                                    tempPropertyTypes.remove(ptype);
                                  } else {
                                    tempPropertyTypes.add(ptype);
                                  }
                                });
                              },
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: resetAll,
                            icon: const Icon(Icons.refresh, size: 16, color: Color(0xFF334155)),
                            label: const Text('Reset', style: TextStyle(color: Color(0xFF334155), fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF003B95),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () {
                              setState(() {
                                _selectedSort = tempSort;
                                _hotelNameQuery = tempName;
                                _popularFilters
                                  ..clear()
                                  ..addAll(tempPopular);
                                _minGuestRating = tempMinRating;
                                _selectedStars
                                  ..clear()
                                  ..addAll(tempStars);
                                _selectedPriceRanges
                                  ..clear()
                                  ..addAll(tempPriceRanges);
                                _selectedAmenities
                                  ..clear()
                                  ..addAll(tempAmenities);
                                _selectedChains
                                  ..clear()
                                  ..addAll(tempChains);
                                _selectedPropertyTypes
                                  ..clear()
                                  ..addAll(tempPropertyTypes);
                              });
                              Navigator.pop(context);
                            },
                            icon: const Icon(Icons.check, size: 17, color: Colors.white),
                            label: const Text('Apply Filters', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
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

  // ===========================================================================
  // DASHED LINE HELPER
  // ===========================================================================
  Widget _buildDashedLine() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxWidth = constraints.constrainWidth();
        const dashWidth = 5.0;
        const dashHeight = 1.0;
        final dashCount = (boxWidth / (2 * dashWidth)).floor();
        return Flex(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          direction: Axis.horizontal,
          children: List.generate(dashCount, (_) {
            return const SizedBox(
              width: dashWidth,
              height: dashHeight,
              child: DecoratedBox(decoration: BoxDecoration(color: Color(0xFFCBD5E1))),
            );
          }),
        );
      },
    );
  }
}

void _showPhotoGallery(BuildContext context, Hotel hotel) {
  final photos = hotel.images.isNotEmpty
      ? hotel.images
      : (hotel.thumbnailImage.isNotEmpty ? [hotel.thumbnailImage] : <String>[]);
  if (photos.isEmpty) return;

  showDialog(
    context: context,
    barrierColor: Colors.black.withOpacity(0.92),
    builder: (ctx) => _HotelPhotoGalleryDialog(
      hotelName: hotel.name,
      photos: photos,
    ),
  );
}

class _HotelPhotoGalleryDialog extends StatefulWidget {
  final String hotelName;
  final List<String> photos;

  const _HotelPhotoGalleryDialog({
    required this.hotelName,
    required this.photos,
  });

  @override
  State<_HotelPhotoGalleryDialog> createState() => _HotelPhotoGalleryDialogState();
}

class _HotelPhotoGalleryDialogState extends State<_HotelPhotoGalleryDialog> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.photos.length;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      child: SafeArea(
        child: Column(
          children: [
            // Top bar: Hotel Name - Photo Gallery | 1 / N | Close
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${widget.hotelName} - Photo Gallery',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${_currentIndex + 1} / $total',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                    style: IconButton.styleFrom(backgroundColor: Colors.white12),
                  ),
                ],
              ),
            ),

            // Main swipeable image with < and > arrows
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PageView.builder(
                    controller: _pageController,
                    itemCount: total,
                    onPageChanged: (i) => setState(() => _currentIndex = i),
                    itemBuilder: (_, i) => InteractiveViewer(
                      child: Center(
                        child: CachedNetworkImage(
                          imageUrl: widget.photos[i],
                          fit: BoxFit.contain,
                          placeholder: (_, __) => const Center(
                            child: CircularProgressIndicator(color: Colors.white),
                          ),
                          errorWidget: (_, __, ___) => const Icon(
                            Icons.broken_image,
                            color: Colors.white54,
                            size: 48,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_currentIndex > 0)
                    Positioned(
                      left: 12,
                      child: IconButton(
                        onPressed: () => _pageController.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        ),
                        icon: const Icon(Icons.chevron_left, color: Colors.white, size: 28),
                        style: IconButton.styleFrom(backgroundColor: Colors.black54),
                      ),
                    ),
                  if (_currentIndex < total - 1)
                    Positioned(
                      right: 12,
                      child: IconButton(
                        onPressed: () => _pageController.nextPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        ),
                        icon: const Icon(Icons.chevron_right, color: Colors.white, size: 28),
                        style: IconButton.styleFrom(backgroundColor: Colors.black54),
                      ),
                    ),
                ],
              ),
            ),

            // Bottom thumbnail strip
            if (total > 1)
              SizedBox(
                height: 76,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  itemCount: total,
                  itemBuilder: (_, i) {
                    final selected = i == _currentIndex;
                    return GestureDetector(
                      onTap: () => _pageController.animateToPage(
                        i,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                      ),
                      child: Container(
                        width: 64,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: selected ? const Color(0xFFEF4444) : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: CachedNetworkImage(
                          imageUrl: widget.photos[i],
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
