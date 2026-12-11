import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/widgets/voyogo_header.dart';
import '../../payment/razorpay_service.dart';
import '../models/hotel.dart';
import '../models/room.dart';
import '../providers/hotel_provider.dart';

class HotelReviewScreen extends ConsumerStatefulWidget {
  final Hotel hotel;
  final HotelRoom room;
  final DateTime checkin;
  final DateTime checkout;
  final int rooms;
  final int adults;
  final int children;
  final Map<String, String> leadGuest;

  const HotelReviewScreen({
    super.key,
    required this.hotel,
    required this.room,
    required this.checkin,
    required this.checkout,
    required this.rooms,
    required this.adults,
    required this.children,
    required this.leadGuest,
  });

  @override
  ConsumerState<HotelReviewScreen> createState() => _HotelReviewScreenState();
}

class _HotelReviewScreenState extends ConsumerState<HotelReviewScreen> {
  late RazorpayService _razorpayService;
  bool _isProcessing = false;
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _razorpayService = RazorpayService();
  }

  @override
  void dispose() {
    _razorpayService.dispose();
    super.dispose();
  }

  void _onPayAndBook() {
    setState(() => _isProcessing = true);

    final nights = widget.checkout.difference(widget.checkin).inDays;
    final roomCharges = widget.room.price * nights * widget.rooms;
    final taxes = widget.room.taxes * nights * widget.rooms;
    final grandTotal = roomCharges + taxes;

    _razorpayService.startPayment(
      amountRupees: grandTotal,
      customerName: '${widget.leadGuest['first_name']} ${widget.leadGuest['last_name']}',
      customerEmail: widget.leadGuest['email'] ?? 'guest@voyogo.com',
      customerPhone: widget.leadGuest['phone'] ?? '9876543210',
      description: 'Hotel Booking: ${widget.hotel.name} ($nights Nights)',
      onComplete: (PaymentResult result) async {
        if (!result.success) {
          setState(() => _isProcessing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result.message ?? 'Payment failed. Please try again.')),
          );
          return;
        }

        final checkinStr = DateFormat('yyyy-MM-dd').format(widget.checkin);
        final checkoutStr = DateFormat('yyyy-MM-dd').format(widget.checkout);

        final booking = await ref.read(hotelProvider.notifier).bookHotel(
          hotel: widget.hotel,
          room: widget.room,
          checkin: checkinStr,
          checkout: checkoutStr,
          rooms: widget.rooms,
          adults: widget.adults,
          children: widget.children,
          totalAmount: grandTotal,
          leadGuest: widget.leadGuest,
          paymentId: result.paymentId ?? 'PAY_${DateTime.now().millisecondsSinceEpoch}',
          orderId: result.orderId ?? 'ORD_${DateTime.now().millisecondsSinceEpoch}',
        );

        if (!mounted) return;
        setState(() => _isProcessing = false);

        if (booking != null) {
          context.go('/hotels/voucher', extra: booking);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payment verified! Hotel booking being generated...')),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final nights = widget.checkout.difference(widget.checkin).inDays;
    final roomCharges = widget.room.price * nights * widget.rooms;
    final taxes = widget.room.taxes * nights * widget.rooms;
    final grandTotal = roomCharges + taxes;
    final totalGuests = widget.adults + widget.children;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Column(
        children: [
          const VoyogoHeader(
            showBackButton: true,
          ),

          // Main Content
          Expanded(
              child: _isProcessing
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: Color(0xFF0D3470)),
                          SizedBox(height: 16),
                          Text('Processing payment & issuing live hotel voucher...', style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(14),
                      children: [
                        // Page Subtitle
                        const Text(
                          'Review your Hotel details',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                        ),
                        const SizedBox(height: 12),

                        // Hotel Details Card (Matching hotel_review.php)
                        _buildHotelDetailsCard(nights, totalGuests),

                        const SizedBox(height: 14),

                        // Primary Guest Info Card
                        _buildGuestInfoCard(),

                        const SizedBox(height: 14),

                        // Fare Breakdown Card
                        _buildFareBreakdownCard(nights, roomCharges, taxes, grandTotal),

                        const SizedBox(height: 20),

                        // Pay Button CTA
                        SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFEA580C), // Orange CTA matching website
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              elevation: 0,
                            ),
                            onPressed: _onPayAndBook,
                            child: Text(
                              'PAY ${_currency.format(grandTotal)} VIA RAZORPAY',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),
                      ],
                    ),
            ),
          ],
        ),
    );
  }



  // Hotel Details Card (Exact Match to hotel_review.php)
  Widget _buildHotelDetailsCard(int nights, int totalGuests) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Header: Hotel Name, Stars, Refundable
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.hotel.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF09204B))),
                          const SizedBox(height: 4),
                          Row(
                            children: List.generate(
                              widget.hotel.starRating,
                              (_) => const Icon(Icons.star, color: Color(0xFFF59E0B), size: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text('Free Cancellation', style: TextStyle(color: Color(0xFF16A34A), fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 13, color: Color(0xFF0284C7)),
                    const SizedBox(width: 4),
                    Expanded(child: Text(widget.hotel.address, style: const TextStyle(fontSize: 12, color: Color(0xFF0284C7), fontWeight: FontWeight.w600))),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // Dates & Duration Strip
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Check-in
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('CHECK-IN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                    const SizedBox(height: 2),
                    Text(DateFormat('MMM d').format(widget.checkin), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                    Text('${DateFormat('EEE').format(widget.checkin)}, 2:00 PM', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                  ],
                ),

                // Dashed Duration
                Column(
                  children: [
                    Container(width: 50, height: 1.5, color: const Color(0xFFCBD5E1)),
                    const SizedBox(height: 4),
                    Text('$nights Night${nights > 1 ? 's' : ''}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
                  ],
                ),

                // Check-out
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('CHECK-OUT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                    const SizedBox(height: 2),
                    Text(DateFormat('MMM d').format(widget.checkout), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                    Text('${DateFormat('EEE').format(widget.checkout)}, 11:00 AM', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ),

          // Bottom Bar (Room Type, Guests, Meals)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: const Color(0xFFF8FAFC),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.room.roomType, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                    Text(widget.room.boardType, style: const TextStyle(fontSize: 11, color: Color(0xFF16A34A), fontWeight: FontWeight.w700)),
                  ],
                ),
                Text(
                  '${widget.rooms} Room • $totalGuests Guest${totalGuests > 1 ? 's' : ''}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF475569)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Guest Information Card
  Widget _buildGuestInfoCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Primary Guest Details', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0D3470))),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.person, size: 16, color: Color(0xFF64748B)),
              const SizedBox(width: 8),
              Text(
                '${widget.leadGuest['title']} ${widget.leadGuest['first_name']} ${widget.leadGuest['last_name']}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.email, size: 16, color: Color(0xFF64748B)),
              const SizedBox(width: 8),
              Text(widget.leadGuest['email'] ?? 'guest@voyogo.com', style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.phone, size: 16, color: Color(0xFF64748B)),
              const SizedBox(width: 8),
              Text('+91 ${widget.leadGuest['phone'] ?? '9876543210'}', style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
            ],
          ),
        ],
      ),
    );
  }

  // Fare Breakdown Card
  Widget _buildFareBreakdownCard(int nights, double roomCharges, double taxes, double grandTotal) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Fare Breakdown', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0D3470))),
          const SizedBox(height: 12),
          _fareRow('Base Room Rate ($nights Nights, ${widget.rooms} Room)', _currency.format(roomCharges)),
          _fareRow('Goods & Services Taxes (GST)', _currency.format(taxes)),
          const Divider(height: 20),
          _fareRow('Total Amount', _currency.format(grandTotal), isTotal: true),
        ],
      ),
    );
  }

  Widget _fareRow(String label, String amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 15 : 13,
              fontWeight: isTotal ? FontWeight.w900 : FontWeight.w600,
              color: isTotal ? const Color(0xFF0D3470) : const Color(0xFF64748B),
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: isTotal ? 18 : 13.5,
              fontWeight: isTotal ? FontWeight.w900 : FontWeight.bold,
              color: isTotal ? const Color(0xFF0F172A) : const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}
