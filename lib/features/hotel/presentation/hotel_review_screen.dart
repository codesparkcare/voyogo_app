import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/widgets/voyogo_header.dart';
import '../../auth/services/user_session_service.dart';
import '../../payment/razorpay_service.dart';
import '../models/hotel.dart';
import '../models/hotel_booking.dart';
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
    this.leadGuest = const {},
  });

  @override
  ConsumerState<HotelReviewScreen> createState() => _HotelReviewScreenState();
}

class _HotelReviewScreenState extends ConsumerState<HotelReviewScreen> {
  late RazorpayService _razorpayService;
  bool _isProcessing = false;
  bool _isLoggedIn = false;
  bool _saveTravellerDetails = true;
  bool _roomExpanded = true;

  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
  final _formKey = GlobalKey<FormState>();

  late List<String> _titles;
  late List<TextEditingController> _firstNameCtrls;
  late List<TextEditingController> _lastNameCtrls;

  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _promoCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _razorpayService = RazorpayService();

    final guestCount = widget.adults > 0 ? widget.adults : 1;
    _titles = List.generate(guestCount, (_) => 'Mr');
    _firstNameCtrls = List.generate(
      guestCount,
      (i) => TextEditingController(text: i == 0 ? (widget.leadGuest['first_name'] ?? '') : ''),
    );
    _lastNameCtrls = List.generate(
      guestCount,
      (i) => TextEditingController(text: i == 0 ? (widget.leadGuest['last_name'] ?? '') : ''),
    );

    _phoneCtrl.text = widget.leadGuest['phone'] ?? '';
    _emailCtrl.text = widget.leadGuest['email'] ?? '';

    _checkLoginStatus(promptIfNotLoggedIn: true);
  }

  void _checkLoginStatus({bool promptIfNotLoggedIn = false}) {
    final user = UserSessionService.instance.currentUser.value;
    final fbUser = FirebaseAuth.instance.currentUser;
    final loggedIn = user != null || fbUser != null;

    setState(() {
      _isLoggedIn = loggedIn;
      if (loggedIn) {
        if (_phoneCtrl.text.isEmpty) {
          final rawPhone = user?.phone ?? fbUser?.phoneNumber ?? '';
          _phoneCtrl.text = rawPhone.replaceAll('+91', '').trim();
        }
        if (_emailCtrl.text.isEmpty) {
          _emailCtrl.text = user?.email ?? fbUser?.email ?? '';
        }
      }
    });

    if (!loggedIn && promptIfNotLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isLoggedIn) {
          _openOtpLogin();
        }
      });
    }
  }

  Future<void> _openOtpLogin() async {
    await context.push('/login');
    if (mounted) {
      _checkLoginStatus(promptIfNotLoggedIn: false);
    }
  }

  @override
  void dispose() {
    _razorpayService.dispose();
    for (final c in _firstNameCtrls) {
      c.dispose();
    }
    for (final c in _lastNameCtrls) {
      c.dispose();
    }
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _promoCtrl.dispose();
    super.dispose();
  }

  void _onContinueToPayment() {
    if (!_isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in with Mobile OTP first to continue.')),
      );
      _openOtpLogin();
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required guest and contact details.')),
      );
      return;
    }

    _onPayAndBook();
  }

  void _onPayAndBook() {
    setState(() => _isProcessing = true);

    final nights = widget.checkout.difference(widget.checkin).inDays;
    final safeNights = nights > 0 ? nights : 1;
    final roomCharges = widget.room.price * safeNights * widget.rooms;
    final taxes = widget.room.taxes * safeNights * widget.rooms;
    final grandTotal = roomCharges + taxes;

    final leadGuestMap = <String, String>{
      'title': _titles.first,
      'first_name': _firstNameCtrls.first.text.trim(),
      'last_name': _lastNameCtrls.first.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
    };

    _razorpayService.startPayment(
      amountRupees: grandTotal,
      customerName: '${leadGuestMap['first_name']} ${leadGuestMap['last_name']}'.trim(),
      customerEmail: leadGuestMap['email']!.isNotEmpty ? leadGuestMap['email']! : 'guest@voyogo.com',
      customerPhone: leadGuestMap['phone']!.isNotEmpty ? leadGuestMap['phone']! : '9876543210',
      description: 'Hotel Booking: ${widget.hotel.name} ($safeNights Nights)',
      onComplete: (PaymentResult result) async {
        if (!result.success) {
          if (mounted) {
            setState(() => _isProcessing = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(result.message ?? 'Payment failed. Please try again.')),
            );
          }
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
          leadGuest: leadGuestMap,
          paymentId: result.paymentId ?? 'PAY_${DateTime.now().millisecondsSinceEpoch}',
          orderId: result.orderId ?? 'ORD_${DateTime.now().millisecondsSinceEpoch}',
        );

        if (!mounted) return;
        setState(() => _isProcessing = false);

        final confirmedBooking = booking ??
            HotelBooking(
              bookingRef: 'VOY-HTL-${DateFormat('yyyyMMdd').format(DateTime.now())}-${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}',
              confirmationNumber: result.paymentId ?? '',
              transactionId: result.paymentId ?? 'PAY_${DateTime.now().millisecondsSinceEpoch}',
              status: 'CONFIRMED',
              hotelName: widget.hotel.name,
              roomType: widget.room.roomType,
              checkin: checkinStr,
              checkout: checkoutStr,
              totalAmount: grandTotal,
              leadGuest: '${leadGuestMap['title']} ${leadGuestMap['first_name']} ${leadGuestMap['last_name']}'.trim(),
              voucherUrl: '',
              createdAt: DateTime.now(),
            );

        context.go('/hotels/voucher', extra: confirmedBooking);
      },
    );
  }

  void _showEssentialInfoModal() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: const [
            Icon(Icons.info_outline, color: Color(0xFF1D4ED8), size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text('Essential Hotel Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Check-in / Check-out:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            SizedBox(height: 4),
            Text('Standard check-in time is 2:00 PM - 4:00 PM. Standard check-out time is 11:00 AM - 12:00 PM.', style: TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
            SizedBox(height: 12),
            Text('Cancellation Policy:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            SizedBox(height: 4),
            Text('Free cancellation up to 48 hours before check-in.', style: TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
            SizedBox(height: 12),
            Text('Guest Identity:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            SizedBox(height: 4),
            Text('Government photo ID required at check-in for all adult guests (Passport, Voter ID, Driving License).', style: TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0D3470), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showInclusionsModal() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: const [
            Icon(Icons.card_giftcard, color: Color(0xFF16A34A), size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text('Room Inclusions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _InclusionRow('Free Room Upgrade Subject to Availability'),
            SizedBox(height: 8),
            _InclusionRow('Wi-Fi'),
            SizedBox(height: 8),
            _InclusionRow('Early Check-in & Late Checkout are subject to Availability'),
            SizedBox(height: 8),
            _InclusionRow('10% off on Food & Beverages at F&B outlets'),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got It'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nights = widget.checkout.difference(widget.checkin).inDays;
    final safeNights = nights > 0 ? nights : 1;
    final roomCharges = widget.room.price * safeNights * widget.rooms;
    final taxes = widget.room.taxes * safeNights * widget.rooms;
    final grandTotal = roomCharges + taxes;
    final thumb = widget.hotel.thumbnailImage.isNotEmpty
        ? widget.hotel.thumbnailImage
        : (widget.hotel.images.isNotEmpty ? widget.hotel.images.first : '');

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: SafeArea(
        child: Column(
          children: [
            const VoyogoHeader(showBackButton: true),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Header & Stepper
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Review Your Hotel Reservation',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Fill primary guest info to confirm your hotel booking',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: const [
                        _StepChip(label: '1. Hotel Selected', done: true),
                        SizedBox(width: 8),
                        _StepChip(label: '2. Guest Information', active: true),
                        SizedBox(width: 8),
                        _StepChip(label: '3. Voucher'),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // 2. OTP Sign-in Banner if not logged in
              if (!_isLoggedIn)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F2952),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Please Sign In with Mobile OTP to Confirm Reservation',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Sign in to guarantee your hotel booking rates, auto-fill guest information, and receive instant voucher.',
                        style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 11.5),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        onPressed: _openOtpLogin,
                        icon: const Icon(Icons.phone_android, size: 16),
                        label: const Text('Sign In with OTP', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      ),
                    ],
                  ),
                ),

              // 3. Review your Hotel details
              const Text(
                'Review your Hotel details',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.hotel.name,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: List.generate(
                        widget.hotel.starRating.round().clamp(1, 5),
                        (_) => const Icon(Icons.star, size: 14, color: Color(0xFFF59E0B)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.hotel.address,
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF1D4ED8)),
                    ),
                    if (widget.room.isRefundable) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          '✓ Free Cancellation',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF16A34A)),
                        ),
                      ),
                    ],
                    const Divider(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: thumb.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: thumb,
                                  width: 82,
                                  height: 68,
                                  fit: BoxFit.cover,
                                  errorWidget: (_, __, ___) => Container(width: 82, height: 68, color: const Color(0xFFE2E8F0)),
                                )
                              : Container(width: 82, height: 68, color: const Color(0xFFE2E8F0)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('CHECK-IN', style: TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                                      Text(DateFormat('MMM dd').format(widget.checkin), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                                      Text('${DateFormat('EEE').format(widget.checkin)}, 4:00 PM', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text('$safeNights Nights', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold)),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      const Text('CHECK-OUT', style: TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                                      Text(DateFormat('MMM dd').format(widget.checkout), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                                      Text('${DateFormat('EEE').format(widget.checkout)}, 4:00 PM', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'ROOMS & GUESTS  ${widget.rooms} Room ${widget.adults} Adults',
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                                  ),
                                  GestureDetector(
                                    onTap: () => context.pop(),
                                    child: const Text(
                                      'CHANGE ROOM',
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF2563EB)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Text(
                      widget.room.roomType.toUpperCase(),
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _showEssentialInfoModal,
                          child: const Text(
                            'Essential Info',
                            style: TextStyle(fontSize: 11.5, color: Color(0xFF2563EB), decoration: TextDecoration.underline),
                          ),
                        ),
                        const SizedBox(width: 14),
                        GestureDetector(
                          onTap: _showInclusionsModal,
                          child: const Text(
                            'Inclusions',
                            style: TextStyle(fontSize: 11.5, color: Color(0xFF2563EB), decoration: TextDecoration.underline),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 4. Fare Summary
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Fare Summary', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Room Rates', style: TextStyle(fontSize: 13, color: Color(0xFF475569))),
                        Text(_currency.format(roomCharges), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Tax & Charges', style: TextStyle(fontSize: 13, color: Color(0xFF475569))),
                        Text(_currency.format(taxes), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Amount:', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                        Text(_currency.format(grandTotal), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 5. Promo Code
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Promo code', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _promoCtrl,
                            decoration: InputDecoration(
                              hintText: 'ENTER PROMO CODE',
                              hintStyle: const TextStyle(fontSize: 12),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          ),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Promo code check is not applicable on this rate.')),
                            );
                          },
                          child: const Icon(Icons.check, size: 18),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 6. Traveller Details
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Traveller Details', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFFD97706)),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Please make sure you enter the Name as per your Government photo id.',
                              style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: () => setState(() => _roomExpanded = !_roomExpanded),
                      child: Row(
                        children: [
                          Icon(_roomExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            'Room 1 (${widget.adults} Adults)',
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    if (_roomExpanded) ...[
                      const SizedBox(height: 10),
                      ...List.generate(_firstNameCtrls.length, (i) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Adult ${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  SizedBox(
                                    width: 78,
                                    child: DropdownButtonFormField<String>(
                                      value: _titles[i],
                                      decoration: InputDecoration(
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                      ),
                                      items: const [
                                        DropdownMenuItem(value: 'Mr', child: Text('Mr', style: TextStyle(fontSize: 13))),
                                        DropdownMenuItem(value: 'Mrs', child: Text('Mrs', style: TextStyle(fontSize: 13))),
                                        DropdownMenuItem(value: 'Ms', child: Text('Ms', style: TextStyle(fontSize: 13))),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) setState(() => _titles[i] = v);
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _firstNameCtrls[i],
                                      decoration: InputDecoration(
                                        hintText: 'First Name / Given Name',
                                        hintStyle: const TextStyle(fontSize: 12),
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                      ),
                                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _lastNameCtrls[i],
                                decoration: InputDecoration(
                                  hintText: 'Last Name / Surname',
                                  hintStyle: const TextStyle(fontSize: 12),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                ),
                                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                    Row(
                      children: [
                        Checkbox(
                          value: _saveTravellerDetails,
                          onChanged: (v) => setState(() => _saveTravellerDetails = v ?? true),
                        ),
                        const Text('Save Entire Traveller details', style: TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 7. Contact Information
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Contact information', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    const Text(
                      'Your ticket and hotels information will be sent here..',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('+91', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                            decoration: InputDecoration(
                              hintText: '10-digit mobile',
                              hintStyle: const TextStyle(fontSize: 12),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            validator: (v) => (v == null || v.trim().length < 10) ? 'Enter 10-digit mobile' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        hintText: 'Email Address',
                        hintStyle: const TextStyle(fontSize: 12),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      validator: (v) => (v == null || !v.contains('@')) ? 'Enter valid email' : null,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 8. Essential Information
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Essential Information', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    SizedBox(height: 10),
                    Text('HOTEL POLICY', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                    SizedBox(height: 6),
                    Text(
                      '• Unmarried couples allowed\n'
                      '• Local ids are allowed Acceptable ID Proofs are Passport, Aadhar, Driving License, and Govt. ID IDs of the same city at the property are allowed\n'
                      '• Pets NOT allowed within the premises\n'
                      '• Non-Veg allowed within the premises Outside food is not allowed\n'
                      '• Certain hotels may have mandatory gala dinner charges for Christmas and New Year\'s Eve, which, if applicable, are payable directly at the property during check-in.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF475569), height: 1.45),
                    ),
                    SizedBox(height: 10),
                    Text('CHECKIN SPECIAL INSTRUCTIONS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                    SizedBox(height: 6),
                    Text(
                      '• These additional charge are not included in the booking amount and will be collected directly at the hotel.\n'
                      '• Extra beds for additional adults are subject to availability at the hotel and may be chargeable.\n'
                      '• Peak-season or long-weekend surcharges may apply as per hotel policy and must be paid directly by the guest.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF475569), height: 1.45),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 9. CONTINUE TO PAYMENT Button
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _isProcessing ? null : _onContinueToPayment,
                  child: _isProcessing
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text(
                          'CONTINUE TO PAYMENT',
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                        ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepChip extends StatelessWidget {
  final String label;
  final bool done;
  final bool active;

  const _StepChip({required this.label, this.done = false, this.active = false});

  @override
  Widget build(BuildContext context) {
    final color = done
        ? const Color(0xFF16A34A)
        : (active ? const Color(0xFF0D3470) : const Color(0xFF94A3B8));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          done ? Icons.check_circle : Icons.radio_button_checked,
          size: 13,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
        ),
      ],
    );
  }
}

class _InclusionRow extends StatelessWidget {
  final String text;
  const _InclusionRow(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check, size: 16, color: Color(0xFF16A34A)),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)))),
      ],
    );
  }
}
