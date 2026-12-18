import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/voyogo_header.dart';
import '../models/hotel.dart';
import '../models/room.dart';

class HotelDetailScreen extends StatefulWidget {
  final Hotel hotel;
  final DateTime checkin;
  final DateTime checkout;
  final int rooms;
  final int adults;
  final int children;
  final String? searchId;
  final String? searchTracingKey;
  final String? city;

  const HotelDetailScreen({
    super.key,
    required this.hotel,
    required this.checkin,
    required this.checkout,
    required this.rooms,
    required this.adults,
    required this.children,
    this.searchId,
    this.searchTracingKey,
    this.city,
  });

  @override
  State<HotelDetailScreen> createState() => _HotelDetailScreenState();
}

class _HotelDetailScreenState extends State<HotelDetailScreen> {
  final _client = ApiClient();
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _photosKey = GlobalKey();
  final GlobalKey _roomsKey = GlobalKey();
  final GlobalKey _amenitiesKey = GlobalKey();
  final GlobalKey _mapKey = GlobalKey();

  bool _isLoading = true;

  List<String> _galleryPhotos = [];
  List<Map<String, dynamic>> _groupedCategories = [];
  List<String> _amenitiesList = [];
  double? _latitude;
  double? _longitude;

  // Room filters
  String _selectedFilter = 'All';
  String _roomSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchLiveHotelDetails();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchLiveHotelDetails() async {
    setState(() {
      _isLoading = true;
    });

    final checkinStr = DateFormat('yyyy-MM-dd').format(widget.checkin);
    final checkoutStr = DateFormat('yyyy-MM-dd').format(widget.checkout);

    try {
      final roomData = List.generate(
        widget.rooms,
        (_) => {
          'adults': widget.adults,
          'children': widget.children,
          'childAges': <int>[],
        },
      );

      final res = await _client.dio.get(
        '${ApiEndpoints.baseUrl}/api/hotel/detail/${widget.hotel.hotelId}',
        queryParameters: {
          if (widget.searchId != null && widget.searchId!.isNotEmpty) 'search_id': widget.searchId,
          if (widget.searchTracingKey != null && widget.searchTracingKey!.isNotEmpty) 'search_tracing_key': widget.searchTracingKey,
          'city': (widget.city != null && widget.city!.isNotEmpty) ? widget.city : widget.hotel.address,
          'checkin': checkinStr,
          'checkout': checkoutStr,
          'rooms': widget.rooms,
          'adults': widget.adults,
          'children': widget.children,
          'roomData': jsonEncode(roomData),
        },
      );

      if (res.statusCode == 200 && res.data['success'] == true) {
        final data = res.data['data'] ?? {};
        final details = data['hotel_details'] ?? {};
        _parseDetailResponse(details);
      } else {
        _parseFallbackFromModel();
      }
    } catch (e, st) {
      if (kDebugMode) {
        print('[HotelDetailScreen Error] $e\n$st');
      }
      _parseFallbackFromModel();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _parseDetailResponse(Map<String, dynamic> details) {
    // Photos Gallery
    List<String> photos = [];
    if (details['gallery'] is List) {
      photos = (details['gallery'] as List).map((e) => e.toString()).toList();
    } else if (details['images'] is List) {
      photos = (details['images'] as List).map((e) => e.toString()).toList();
    }
    if (photos.isEmpty && widget.hotel.images.isNotEmpty) {
      photos = widget.hotel.images;
    }
    if (photos.isEmpty) {
      photos = [widget.hotel.thumbnailImage];
    }
    _galleryPhotos = photos;

    // Amenities
    if (details['amenities'] is List) {
      _amenitiesList = (details['amenities'] as List).map((e) => e.toString()).toList();
    } else {
      _amenitiesList = widget.hotel.amenities;
    }

    // Coordinates
    _latitude = (details['latitude'] ?? details['lat'] ?? widget.hotel.latitude) is num
        ? ((details['latitude'] ?? details['lat'] ?? widget.hotel.latitude) as num).toDouble()
        : double.tryParse((details['latitude'] ?? details['lat'] ?? widget.hotel.latitude ?? '').toString());
    _longitude = (details['longitude'] ?? details['lng'] ?? widget.hotel.longitude) is num
        ? ((details['longitude'] ?? details['lng'] ?? widget.hotel.longitude) as num).toDouble()
        : double.tryParse((details['longitude'] ?? details['lng'] ?? widget.hotel.longitude ?? '').toString());

    // Room Types Grouping (Matching hotel_detail.php)
    final roomTypes = (details['room_types'] as List?) ?? [];
    final nightsCount = widget.checkout.difference(widget.checkin).inDays;
    final cancelDateDisplay = DateFormat('dd MMM yyyy').format(widget.checkin.subtract(const Duration(days: 1)));

    Map<String, Map<String, dynamic>> categoryMap = {};
    bool firstRateOverall = true;

    for (var i = 0; i < roomTypes.length; i++) {
      final rt = Map<String, dynamic>.from(roomTypes[i]);
      final rawName = (rt['name'] ?? 'Deluxe Room').toString().trim();
      var catName = rawName;
      if (catName.contains(' - ')) {
        catName = catName.split(' - ').first.trim();
      }
      if (catName.isEmpty) catName = 'Deluxe Room';

      if (!categoryMap.containsKey(catName)) {
        List<String> catImgs = [];
        if (rt['images'] is List) {
          catImgs = (rt['images'] as List).map((e) => e.toString()).toList();
        }
        if (catImgs.isEmpty) {
          catImgs = _galleryPhotos.take(4).toList();
        }

        categoryMap[catName] = {
          'category_name': catName,
          'images': catImgs,
          'rates': <Map<String, dynamic>>[],
        };
      }

      var boardName = (rt['board'] ?? 'Room Only').toString().trim();
      if (boardName.toLowerCase() == 'bed and breakfast' || boardName.toLowerCase() == 'bedandbreakfast') {
        boardName = 'Breakfast Included';
      } else if (boardName.isEmpty || boardName.toLowerCase() == 'other' || boardName.toLowerCase() == 'roomonly') {
        boardName = 'Room Only';
      }

      final isRefundable = rt['refundable'] == true || rt['is_refundable'] == true;
      final cancelText = (rt['cancellation'] ?? (isRefundable ? 'Free cancellation till $cancelDateDisplay' : '')).toString();

      var rateTitle = boardName;
      if (isRefundable && !rateTitle.toLowerCase().contains('free cancellation') && !rateTitle.toLowerCase().contains('cancellation')) {
        rateTitle += ' | Free Cancellation';
      }

      final pricePerNight = (rt['price_per_night'] as num?)?.toDouble() ?? (rt['price'] as num?)?.toDouble() ?? widget.hotel.pricePerNight;
      final totalPrice = (rt['total_price'] as num?)?.toDouble() ?? (pricePerNight * nightsCount);
      var strikePrice = (rt['published_rate'] as num?)?.toDouble() ?? (pricePerNight * 1.25).roundToDouble();
      if (strikePrice <= pricePerNight) {
        strikePrice = (pricePerNight * 1.25).roundToDouble();
      }
      final tax = (rt['tax_amount'] as num?)?.toDouble() ?? (pricePerNight * 0.12).roundToDouble();
      final saved = (strikePrice - pricePerNight).clamp(0.0, double.infinity);

      final isRecommended = firstRateOverall;
      if (firstRateOverall) firstRateOverall = false;

      final urgencyTag = (rt['urgency'] ?? (isRefundable ? '1 Room Left' : '')).toString();

      (categoryMap[catName]!['rates'] as List<Map<String, dynamic>>).add({
        'title': rateTitle,
        'refundable': isRefundable,
        'is_recommended': isRecommended,
        'board': boardName,
        'inclusions': (rt['inclusions'] is List) ? (rt['inclusions'] as List).map((e) => e.toString()).toList() : [boardName],
        'cancellation': cancelText,
        'urgency': urgencyTag,
        'strike_price': strikePrice,
        'price': pricePerNight,
        'total_price': totalPrice,
        'tax': tax,
        'saved': saved,
        'room_id': (rt['room_id'] ?? 'RM_${i + 1}').toString(),
        'room_group_id': (rt['room_group_id'] ?? 'RG_1').toString(),
        'recommendation_id': (rt['recommendation_id'] ?? '').toString(),
        'provider': (rt['provider'] ?? widget.hotel.provider).toString(),
      });
    }

    if (categoryMap.isNotEmpty) {
      _groupedCategories = categoryMap.values.toList();
    } else {
      _parseFallbackFromModel();
    }
  }

  void _parseFallbackFromModel() {
    _galleryPhotos = widget.hotel.images.isNotEmpty ? widget.hotel.images : [widget.hotel.thumbnailImage];
    _amenitiesList = widget.hotel.amenities;
    _latitude = widget.hotel.latitude;
    _longitude = widget.hotel.longitude;

    final nightsCount = widget.checkout.difference(widget.checkin).inDays;

    _groupedCategories = [
      {
        'category_name': 'Deluxe Room 1BHK',
        'images': _galleryPhotos.take(4).toList(),
        'rates': [
          {
            'title': 'Room Only',
            'refundable': false,
            'is_recommended': false,
            'board': 'Room Only',
            'inclusions': ['Room Only'],
            'cancellation': '',
            'urgency': '',
            'strike_price': (widget.hotel.pricePerNight * 1.25).roundToDouble(),
            'price': widget.hotel.pricePerNight,
            'total_price': widget.hotel.pricePerNight * nightsCount,
            'tax': (widget.hotel.pricePerNight * 0.12).roundToDouble(),
            'saved': (widget.hotel.pricePerNight * 0.25).roundToDouble(),
            'room_id': 'RM_DLX_1',
            'room_group_id': 'RG_1',
            'recommendation_id': 'REC_1',
            'provider': widget.hotel.provider,
          },
          {
            'title': 'Room Only | Free Cancellation',
            'refundable': true,
            'is_recommended': true,
            'board': 'Room Only',
            'inclusions': ['Free High-Speed WiFi Included'],
            'cancellation': 'Free cancellation until 48 hours before check-in',
            'urgency': '1 Room Left',
            'strike_price': ((widget.hotel.pricePerNight + 500) * 1.25).roundToDouble(),
            'price': widget.hotel.pricePerNight + 500,
            'total_price': (widget.hotel.pricePerNight + 500) * nightsCount,
            'tax': ((widget.hotel.pricePerNight + 500) * 0.12).roundToDouble(),
            'saved': ((widget.hotel.pricePerNight + 500) * 0.25).roundToDouble(),
            'room_id': 'RM_DLX_2',
            'room_group_id': 'RG_1',
            'recommendation_id': 'REC_2',
            'provider': widget.hotel.provider,
          },
        ],
      },
    ];
  }

  void _scrollToSection(GlobalKey key) {
    final context = key.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(context, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  void _onSelectRate(Map<String, dynamic> rateData, String categoryName) {
    final room = HotelRoom(
      roomId: rateData['room_id'] ?? 'RM_1',
      roomType: '$categoryName (${rateData['board']})',
      bedType: '1 King Bed',
      price: (rateData['price'] as num).toDouble(),
      taxes: (rateData['tax'] as num).toDouble(),
      boardType: rateData['board'].toString(),
      isRefundable: rateData['refundable'] == true,
    );

    context.push('/hotels/review', extra: {
      'hotel': widget.hotel,
      'room': room,
      'checkin': widget.checkin,
      'checkout': widget.checkout,
      'rooms': widget.rooms,
      'adults': widget.adults,
      'children': widget.children,
    });
  }

  void _showAllPhotosModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      builder: (_) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text('${widget.hotel.name} Gallery (${_galleryPhotos.length})'),
          ),
          body: PageView.builder(
            itemCount: _galleryPhotos.length,
            itemBuilder: (_, idx) {
              return InteractiveViewer(
                child: Center(
                  child: CachedNetworkImage(
                    imageUrl: _galleryPhotos[idx],
                    fit: BoxFit.contain,
                    placeholder: (_, __) => const Center(child: CircularProgressIndicator(color: Colors.white)),
                    errorWidget: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.white54, size: 50),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final nights = widget.checkout.difference(widget.checkin).inDays;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Column(
        children: [
          const VoyogoHeader(showBackButton: true),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF0D3470)))
                : SingleChildScrollView(
                    controller: _scrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Hotel Top Title & Price Strip (Screenshot 1)
                        _buildHotelHeaderStrip(nights),

                        // 2. Section Navigation Tabs Bar (Screenshot 1)
                        _buildSectionTabsBar(),

                        // 3. Hero Photo Gallery Grid (Screenshot 1)
                        KeyedSubtree(
                          key: _photosKey,
                          child: _buildHeroPhotosGrid(),
                        ),

                        const SizedBox(height: 12),

                        // 4. Check-in/Out & Guest Review Summary Card (Screenshot 1)
                        _buildSummaryCard(nights),

                        const SizedBox(height: 16),

                        // 5. Rooms & Rates Section (Screenshot 1 & 2)
                        KeyedSubtree(
                          key: _roomsKey,
                          child: _buildRoomsAndRatesSection(nights),
                        ),

                        const SizedBox(height: 16),

                        // 6. Hotel Amenities Section (Screenshot 2)
                        KeyedSubtree(
                          key: _amenitiesKey,
                          child: _buildHotelAmenitiesSection(),
                        ),

                        const SizedBox(height: 16),

                        // 7. Location & Surroundings Map Section (Screenshot 2 & 3)
                        KeyedSubtree(
                          key: _mapKey,
                          child: _buildLocationMapSection(),
                        ),

                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 1. TOP HOTEL HEADER & PRICE STRIP (Matching Screenshot 1)
  // ===========================================================================
  Widget _buildHotelHeaderStrip(int nights) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.hotel.name,
                            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF09204B)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: List.generate(
                        widget.hotel.starRating,
                        (_) => const Icon(Icons.star, color: Color(0xFFF59E0B), size: 15),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _currency.format(widget.hotel.pricePerNight),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                  ),
                  Text(
                    '+ ${_currency.format(widget.hotel.pricePerNight * 0.12)} Tax & Fees',
                    style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on, size: 14, color: Color(0xFF0284C7)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  widget.hotel.address,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. SECTION NAVIGATION TABS BAR (PHOTOS | ROOM & RATES | AMENITIES | MAP)
  // ===========================================================================
  Widget _buildSectionTabsBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0)), bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _tabItem('PHOTOS', () => _scrollToSection(_photosKey)),
          _tabItem('ROOM & RATES', () => _scrollToSection(_roomsKey)),
          _tabItem('HOTEL AMENITIES', () => _scrollToSection(_amenitiesKey)),
          _tabItem('MAP', () => _scrollToSection(_mapKey)),
        ],
      ),
    );
  }

  Widget _tabItem(String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Text(
          title,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF0D3470), letterSpacing: 0.5),
        ),
      ),
    );
  }

  // ===========================================================================
  // 3. HERO PHOTO GALLERY GRID (1 Large + 4 Small Photos with View All Badge)
  // ===========================================================================
  Widget _buildHeroPhotosGrid() {
    final photos = _galleryPhotos;
    final mainPhoto = photos.isNotEmpty ? photos[0] : widget.hotel.thumbnailImage;
    final subPhotos = photos.length > 1 ? photos.sublist(1, photos.length.clamp(1, 5)) : <String>[];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(12),
      child: AspectRatio(
        aspectRatio: 1.6,
        child: Row(
          children: [
            // Left Main Large Photo
            Expanded(
              flex: 3,
              child: GestureDetector(
                onTap: _showAllPhotosModal,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: mainPhoto,
                    fit: BoxFit.cover,
                    height: double.infinity,
                    placeholder: (_, __) => Container(color: const Color(0xFFE2E8F0)),
                    errorWidget: (_, __, ___) => Container(color: const Color(0xFFCBD5E1), child: const Icon(Icons.hotel, color: Color(0xFF64748B))),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            // Right 2x2 Grid of Sub-Photos
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(child: _photoGridCell(subPhotos.isNotEmpty ? subPhotos[0] : mainPhoto, 0)),
                        const SizedBox(width: 6),
                        Expanded(child: _photoGridCell(subPhotos.length > 1 ? subPhotos[1] : mainPhoto, 1)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(child: _photoGridCell(subPhotos.length > 2 ? subPhotos[2] : mainPhoto, 2)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _photoGridCell(
                            subPhotos.length > 3 ? subPhotos[3] : mainPhoto,
                            3,
                            overlayCount: photos.length > 5 ? photos.length : null,
                          ),
                        ),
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

  Widget _photoGridCell(String url, int index, {int? overlayCount}) {
    return GestureDetector(
      onTap: _showAllPhotosModal,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: const Color(0xFFE2E8F0)),
              errorWidget: (_, __, ___) => Container(color: const Color(0xFFCBD5E1)),
            ),
            if (overlayCount != null)
              Container(
                color: Colors.black54,
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_a_photo, size: 12, color: Colors.white),
                    const SizedBox(width: 4),
                    Text('View All($overlayCount)', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 4. CHECK-IN / CHECK-OUT & GUEST REVIEW SUMMARY CARD (Matching Screenshot 1)
  // ===========================================================================
  Widget _buildSummaryCard(int nights) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('CHECK-IN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                  const SizedBox(height: 2),
                  Text(DateFormat('d').format(widget.checkin), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                  Text(DateFormat("MMM''yy").format(widget.checkin), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                  Text(DateFormat('EEEE').format(widget.checkin), style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(20)),
                child: Text('----- $nights Nights -----', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('CHECK-OUT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                  const SizedBox(height: 2),
                  Text(DateFormat('d').format(widget.checkout), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                  Text(DateFormat("MMM''yy").format(widget.checkout), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                  Text(DateFormat('EEEE').format(widget.checkout), style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ROOMS & GUESTS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                  const SizedBox(height: 2),
                  Text('${widget.rooms} Room  ${widget.adults} Guest', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFF16A34A), borderRadius: BorderRadius.circular(6)),
                child: Row(
                  children: [
                    Text('${widget.hotel.guestRating}', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900)),
                    const SizedBox(width: 6),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Excellent', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                        Text('${widget.hotel.reviewCount} ratings', style: const TextStyle(color: Colors.white70, fontSize: 9.5)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 5. ROOMS & RATES SECTION (Grouped Categories Matching Screenshot 1 & 2)
  // ===========================================================================
  Widget _buildRoomsAndRatesSection(int nights) {
    // Apply Filter & Search query
    var filteredCategories = <Map<String, dynamic>>[];

    for (var cat in _groupedCategories) {
      final rates = (cat['rates'] as List<Map<String, dynamic>>? ?? []).where((r) {
        if (_selectedFilter == 'Breakfast' && !r['board'].toString().toLowerCase().contains('breakfast')) {
          return false;
        }
        if (_selectedFilter == 'Cancellation Available' && r['refundable'] != true) {
          return false;
        }
        if (_roomSearchQuery.isNotEmpty) {
          final q = _roomSearchQuery.toLowerCase();
          final title = cat['category_name'].toString().toLowerCase();
          final rateTitle = r['title'].toString().toLowerCase();
          if (!title.contains(q) && !rateTitle.contains(q)) {
            return false;
          }
        }
        return true;
      }).toList();

      if (rates.isNotEmpty) {
        filteredCategories.add({
          'category_name': cat['category_name'],
          'images': cat['images'],
          'rates': rates,
        });
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text('Rooms & Rates', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF09204B))),
        ),
        const SizedBox(height: 10),

        // Filter Bar & Search Bar (Screenshot 1)
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 14),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text('Filter rooms by :', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
                    const SizedBox(width: 8),
                    _filterChip('All'),
                    _filterChip('Breakfast'),
                    _filterChip('Cancellation Available'),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                onChanged: (val) => setState(() => _roomSearchQuery = val.trim()),
                decoration: InputDecoration(
                  hintText: 'Search rooms',
                  hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                  suffixIcon: const Icon(Icons.search, size: 16, color: Color(0xFF64748B)),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        if (filteredCategories.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: Text('No rooms match the selected criteria.', style: TextStyle(color: Color(0xFF64748B)))),
          )
        else
          ...filteredCategories.map((cat) => _buildRoomCategoryCard(cat, nights)),
      ],
    );
  }

  Widget _filterChip(String label) {
    final isSelected = _selectedFilter == label;
    return InkWell(
      onTap: () => setState(() => _selectedFilter = label),
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0D3470) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: isSelected ? const Color(0xFF0D3470) : const Color(0xFFCBD5E1)),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : const Color(0xFF334155)),
        ),
      ),
    );
  }

  // Grouped Category Card (Matching Screenshot 1 & 2)
  Widget _buildRoomCategoryCard(Map<String, dynamic> cat, int nights) {
    final catName = cat['category_name'].toString();
    final images = (cat['images'] as List? ?? []).map((e) => e.toString()).toList();
    final heroImg = images.isNotEmpty ? images[0] : widget.hotel.thumbnailImage;
    final rates = cat['rates'] as List<Map<String, dynamic>>? ?? [];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(catName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF09204B))),
          ),

          // Category Image Box (With 4 room photos badge)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                children: [
                  CachedNetworkImage(
                    imageUrl: heroImg,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: const Color(0xFFE2E8F0)),
                    errorWidget: (_, __, ___) => Container(color: const Color(0xFFCBD5E1)),
                  ),
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(4)),
                      child: Text('${images.length > 1 ? images.length : 4} room photos', style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Rates Cards
          ...rates.map((r) => _buildRateOptionBox(r, catName, nights)),
        ],
      ),
    );
  }

  // Rate Option Box (Matching Screenshot 1 & 2)
  Widget _buildRateOptionBox(Map<String, dynamic> r, String categoryName, int nights) {
    final isRecommended = r['is_recommended'] == true;
    final strikePrice = (r['strike_price'] as num).toDouble();
    final price = (r['price'] as num).toDouble();
    final tax = (r['tax'] as num).toDouble();
    final saved = (r['saved'] as num).toDouble();
    final urgency = r['urgency'].toString();
    final cancellation = r['cancellation'].toString();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isRecommended ? const Color(0xFFE11D48) : const Color(0xFFCBD5E1), width: isRecommended ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isRecommended)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: const BoxDecoration(
                color: Color(0xFFE11D48),
                borderRadius: BorderRadius.only(topLeft: Radius.circular(6), bottomRight: Radius.circular(8)),
              ),
              child: const Text('Recommended', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
            ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(r['board'].toString(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                    if (r['refundable'] != true)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(4)),
                        child: const Text('Non-Refundable', style: TextStyle(color: Color(0xFFDC2626), fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),

                const SizedBox(height: 6),

                // Inclusions
                Row(
                  children: const [
                    Icon(Icons.check, size: 13, color: Color(0xFF16A34A)),
                    SizedBox(width: 4),
                    Text('Free High-Speed WiFi', style: TextStyle(fontSize: 11.5, color: Color(0xFF334155), fontWeight: FontWeight.w600)),
                  ],
                ),

                if (cancellation.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(cancellation, style: const TextStyle(fontSize: 11, color: Color(0xFF16A34A), fontWeight: FontWeight.w600)),
                ],

                const SizedBox(height: 10),

                // Price Row (Matching Screenshot 1 & 2)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (strikePrice > price)
                          Text(_currency.format(strikePrice), style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), decoration: TextDecoration.lineThrough)),
                        Text(_currency.format(price), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                        Text('+ ${_currency.format(tax)} Tax and Fees', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                        if (saved > 0)
                          Text('You save ${_currency.format(saved)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF16A34A))),
                      ],
                    ),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (urgency.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text('🔔 $urgency', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFFEA580C))),
                          ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFDC2626),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            elevation: 0,
                          ),
                          onPressed: () => _onSelectRate(r, categoryName),
                          child: const Text('Book Now', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Deal Tag Banner (Screenshot 2)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(4)),
                  child: const Text('DEAL  SBI Credit Card Offer- Save up to INR 7000 on Promocode ATSBIDEALS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF047857))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 6. HOTEL AMENITIES SECTION (Matching Screenshot 2)
  // ===========================================================================
  Widget _buildHotelAmenitiesSection() {
    final amenities = _amenitiesList.isNotEmpty
        ? _amenitiesList
        : [
            'Free High-Speed WiFi',
            'Swimming Pool',
            'Multi-Cuisine Restaurant',
            '24h Fitness Center',
            'Wellness & Spa',
            'Safe Deposit Box',
            'Secure Parking',
            'Airport Shuttle Transfer',
            'Cocktail Lounge & Bar',
            '24-Hour Front Desk',
            'Express Laundry Service',
            'Climate Control Air-Con',
          ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.king_bed_outlined, color: Color(0xFF0D3470), size: 20),
              SizedBox(width: 8),
              Text('Hotel Amenities', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF09204B))),
            ],
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: amenities.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 3.6,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemBuilder: (_, idx) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Icon(_getAmenityIcon(amenities[idx]), size: 16, color: const Color(0xFF0284C7)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        amenities[idx],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  IconData _getAmenityIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('wifi') || n.contains('internet')) return Icons.wifi;
    if (n.contains('pool') || n.contains('swimming')) return Icons.pool;
    if (n.contains('restaurant') || n.contains('food') || n.contains('dining')) return Icons.restaurant;
    if (n.contains('gym') || n.contains('fitness')) return Icons.fitness_center;
    if (n.contains('spa') || n.contains('wellness')) return Icons.spa;
    if (n.contains('parking')) return Icons.local_parking;
    if (n.contains('bar') || n.contains('lounge')) return Icons.local_bar;
    if (n.contains('shuttle') || n.contains('airport')) return Icons.airport_shuttle;
    if (n.contains('laundry')) return Icons.local_laundry_service;
    if (n.contains('air') || n.contains('climate') || n.contains('ac')) return Icons.ac_unit;
    return Icons.check_circle_outline;
  }

  // ===========================================================================
  // 7. LOCATION & SURROUNDINGS MAP SECTION (Matching Screenshot 2 & 3)
  // ===========================================================================
  Widget _buildLocationMapSection() {
    final lat = _latitude ?? 15.50788;
    final lng = _longitude ?? 73.80201;

    final html = '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <style>
    html, body, #map { margin: 0; padding: 0; width: 100%; height: 100%; background: #e2e8f0; }
  </style>
</head>
<body>
  <div id="map"></div>
  <script>
    var map = L.map('map', { zoomControl: true }).setView([$lat, $lng], 14);
    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', { maxZoom: 18 }).addTo(map);
    var redPinSvg = '<svg width="28" height="36" viewBox="0 0 28 36" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M14 0C6.268 0 0 6.268 0 14c0 9.625 14 22 14 22s14-12.375 14-22C28 6.268 21.732 0 14 0z" fill="#EF4444"/><circle cx="14" cy="13.5" r="5.5" fill="#FFFFFF"/></svg>';
    var icon = L.divIcon({ className: 'custom-div-icon', html: redPinSvg, iconSize: [28, 36], iconAnchor: [14, 36] });
    L.marker([$lat, $lng], { icon: icon }).addTo(map).bindPopup('<b>${widget.hotel.name}</b><br>${widget.hotel.address}').openPopup();
  </script>
</body>
</html>
''';

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.map, color: Color(0xFF0D3470), size: 20),
              SizedBox(width: 8),
              Text('Location & Surroundings', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF09204B))),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on, size: 14, color: Color(0xFFEF4444)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  widget.hotel.address,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569), fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: WebViewWidget(
                controller: WebViewController()
                  ..setJavaScriptMode(JavaScriptMode.unrestricted)
                  ..loadHtmlString(html, baseUrl: 'https://voyogos.com'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
