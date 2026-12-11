import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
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

  const HotelDetailScreen({
    super.key,
    required this.hotel,
    required this.checkin,
    required this.checkout,
    required this.rooms,
    required this.adults,
    required this.children,
  });

  @override
  State<HotelDetailScreen> createState() => _HotelDetailScreenState();
}

class _HotelDetailScreenState extends State<HotelDetailScreen> {
  int _activePhotoIndex = 0;
  final PageController _pageController = PageController();
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onSelectRoom(HotelRoom room) {
    context.push('/hotels/guests', extra: {
      'hotel': widget.hotel,
      'room': room,
      'checkin': widget.checkin,
      'checkout': widget.checkout,
      'rooms': widget.rooms,
      'adults': widget.adults,
      'children': widget.children,
    });
  }

  @override
  Widget build(BuildContext context) {
    final nights = widget.checkout.difference(widget.checkin).inDays;
    final images = widget.hotel.images.isNotEmpty ? widget.hotel.images : [widget.hotel.thumbnailImage];

    // Curated room options matching hotel_detail.php
    final roomCategories = [
      {
        'category': 'Deluxe Room',
        'image': 'https://images.unsplash.com/photo-1590490360182-c33d57733427?auto=format&fit=crop&w=600&q=80',
        'specs': '1 King Bed • 350 sq.ft • City / Garden View',
        'rates': [
          HotelRoom(
            roomId: 'RM_DLX_RO',
            roomType: 'Deluxe Room (Room Only)',
            bedType: '1 King Bed',
            price: widget.hotel.pricePerNight,
            taxes: widget.hotel.pricePerNight * 0.12,
            boardType: 'Room Only',
            isRefundable: true,
          ),
          HotelRoom(
            roomId: 'RM_DLX_BF',
            roomType: 'Deluxe Room with Breakfast',
            bedType: '1 King Bed',
            price: widget.hotel.pricePerNight + 750,
            taxes: (widget.hotel.pricePerNight + 750) * 0.12,
            boardType: 'Free Breakfast Included',
            isRefundable: true,
          ),
        ],
      },
      {
        'category': 'Super Deluxe Sea View',
        'image': 'https://images.unsplash.com/photo-1582719478250-c89cae4dc85b?auto=format&fit=crop&w=600&q=80',
        'specs': '1 King Bed or 2 Twin Beds • 450 sq.ft • Balcony Sea View',
        'rates': [
          HotelRoom(
            roomId: 'RM_SDLX_BF',
            roomType: 'Super Deluxe Sea View with Breakfast',
            bedType: '1 King Bed',
            price: widget.hotel.pricePerNight * 1.3,
            taxes: (widget.hotel.pricePerNight * 1.3) * 0.12,
            boardType: 'Free Breakfast Included',
            isRefundable: true,
          ),
        ],
      },
      {
        'category': 'Executive Luxury Suite',
        'image': 'https://images.unsplash.com/photo-1571896349842-33c89424de2d?auto=format&fit=crop&w=600&q=80',
        'specs': '1 Master King Bed + Living Area • 650 sq.ft • Jacuzzi & Sea View',
        'rates': [
          HotelRoom(
            roomId: 'RM_EXEC_ALL',
            roomType: 'Executive Suite - All Meals Included',
            bedType: '1 Master King Bed',
            price: widget.hotel.pricePerNight * 1.7,
            taxes: (widget.hotel.pricePerNight * 1.7) * 0.18,
            boardType: 'Breakfast, Lunch & Dinner Included',
            isRefundable: true,
          ),
        ],
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Column(
        children: [
          const VoyogoHeader(
            showBackButton: true,
          ),

          // Scrollable Content
          Expanded(
              child: ListView(
                children: [
                  // 1. Photo Gallery Carousel
                  _buildPhotoGallery(images),

                  // 2. Hotel Title & Info Strip (Matching hotel_detail.php)
                  _buildHotelHeaderStrip(nights),

                  const SizedBox(height: 12),

                  // 3. Property Highlights & Amenities
                  _buildPropertyHighlights(),

                  const SizedBox(height: 12),

                  // 4. Check-in / Check-out Timing Strip
                  _buildCheckinStrip(nights),

                  const SizedBox(height: 16),

                  // 5. Room Categories & Rate Cards Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Available Room Categories',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0D3470)),
                        ),
                        Text(
                          '${widget.rooms} Room, $nights Nights',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Room Categories List (Matching .room-category-card)
                  ...roomCategories.map((cat) => _buildRoomCategoryCard(cat)),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
    );
  }



  // Photo Gallery Carousel
  Widget _buildPhotoGallery(List<String> images) {
    return SizedBox(
      height: 220,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: images.length,
            onPageChanged: (i) => setState(() => _activePhotoIndex = i),
            itemBuilder: (context, index) {
              return CachedNetworkImage(
                imageUrl: images[index],
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: const Color(0xFFE2E8F0)),
                errorWidget: (_, __, ___) => Container(
                  color: const Color(0xFFCBD5E1),
                  child: const Icon(Icons.hotel, size: 50, color: Color(0xFF64748B)),
                ),
              );
            },
          ),
          // Photo Counter Badge
          Positioned(
            bottom: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xCC0F172A),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.photo_camera, size: 13, color: Colors.white),
                  const SizedBox(width: 5),
                  Text('${_activePhotoIndex + 1} / ${images.length} Photos', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Hotel Header Strip
  Widget _buildHotelHeaderStrip(int nights) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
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
                    Text(widget.hotel.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF09204B))),
                    const SizedBox(height: 4),
                    Row(
                      children: List.generate(
                        widget.hotel.starRating,
                        (_) => const Icon(Icons.star, color: Color(0xFFF59E0B), size: 16),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: const Color(0xFF0D3470), borderRadius: BorderRadius.circular(6)),
                child: Row(
                  children: [
                    const Icon(Icons.star, size: 12, color: Color(0xFFF59E0B)),
                    const SizedBox(width: 4),
                    Text('${widget.hotel.guestRating} / 5', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              const Icon(Icons.location_on, size: 15, color: Color(0xFF0284C7)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(widget.hotel.address, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Price starts from', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                  Text(_currency.format(widget.hotel.pricePerNight), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                  const Text('per night • excl. taxes', style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                ],
              ),
              if (widget.hotel.hasFreeCancel)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.check_circle, size: 13, color: Color(0xFF16A34A)),
                      SizedBox(width: 4),
                      Text('Free Cancellation', style: TextStyle(color: Color(0xFF16A34A), fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // Property Highlights
  Widget _buildPropertyHighlights() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Property Amenities & Highlights', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0D3470))),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.hotel.amenities.map((a) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
                child: Text(a, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // Check-in / Check-out Strip
  Widget _buildCheckinStrip(int nights) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('CHECK-IN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
              const SizedBox(height: 2),
              Text(DateFormat('d MMM yyyy').format(widget.checkin), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
              const Text('From 2:00 PM', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(20)),
            child: Text('$nights Nights', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0D3470))),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('CHECK-OUT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
              const SizedBox(height: 2),
              Text(DateFormat('d MMM yyyy').format(widget.checkout), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
              const Text('Until 11:00 AM', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            ],
          ),
        ],
      ),
    );
  }

  // Room Category Card (Matching .room-category-card)
  Widget _buildRoomCategoryCard(Map<String, dynamic> cat) {
    final title = cat['category'] as String;
    final imgUrl = cat['image'] as String;
    final specs = cat['specs'] as String;
    final rates = cat['rates'] as List<HotelRoom>;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Room Category Title
          Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: Color(0xFF09204B))),
          const SizedBox(height: 8),

          // Room Image & Specs
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CachedNetworkImage(
              imageUrl: imgUrl,
              height: 140,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.king_bed, size: 14, color: Color(0xFF64748B)),
              const SizedBox(width: 4),
              Expanded(child: Text(specs, style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569), fontWeight: FontWeight.w600))),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),

          // Independent Rate Cards (Matching .rate-card-box in hotel_detail.php)
          ...rates.map((room) => _buildRateCardBox(room)),
        ],
      ),
    );
  }

  // Independent Rate Card Box
  Widget _buildRateCardBox(HotelRoom room) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(room.boardType, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF0D3470))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(4)),
                child: const Text('Free Cancel', style: TextStyle(color: Color(0xFF16A34A), fontSize: 10.5, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: const [
              Icon(Icons.wifi, size: 12, color: Color(0xFF64748B)),
              SizedBox(width: 4),
              Text('Free High-Speed WiFi Included', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_currency.format(room.price), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                  Text('+ ${_currency.format(room.taxes)} taxes / night', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                ],
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEA580C), // Solid orange matching website
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  elevation: 0,
                ),
                onPressed: () => _onSelectRoom(room),
                child: const Text('SELECT ROOM', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
