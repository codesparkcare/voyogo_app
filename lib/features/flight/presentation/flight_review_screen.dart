import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../payment/razorpay_service.dart';
import '../models/flight.dart';
import '../models/passenger.dart';
import '../providers/flight_provider.dart';

class FlightReviewScreen extends ConsumerStatefulWidget {
  final Flight flight;
  final Flight? returnFlight;
  final String tui;
  final List<Passenger> passengers;
  final Map<String, String> contact;
  final DateTime deptDate;
  final List<String> selectedSeats;
  final String? selectedMeal;
  final String? selectedBaggage;
  final double addonsTotal;

  const FlightReviewScreen({
    super.key,
    required this.flight,
    this.returnFlight,
    required this.tui,
    required this.passengers,
    required this.contact,
    required this.deptDate,
    required this.selectedSeats,
    this.selectedMeal,
    this.selectedBaggage,
    required this.addonsTotal,
  });

  @override
  ConsumerState<FlightReviewScreen> createState() => _FlightReviewScreenState();
}

class _FlightReviewScreenState extends ConsumerState<FlightReviewScreen> {
  late RazorpayService _razorpayService;
  bool _isProcessing = false;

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

  double _computeOnwardFare() => widget.flight.isTotalGroupFare
      ? widget.flight.price
      : widget.flight.price * widget.passengers.length;

  double _computeReturnFare() {
    if (widget.returnFlight == null) return 0.0;
    return widget.returnFlight!.isTotalGroupFare
        ? widget.returnFlight!.price
        : widget.returnFlight!.price * widget.passengers.length;
  }

  void _onPayAndBook() {
    setState(() => _isProcessing = true);

    final baseFare = _computeOnwardFare();
    final returnFare = _computeReturnFare();
    final grandTotal = baseFare + returnFare + widget.addonsTotal;

    final tripDesc = widget.returnFlight != null
        ? 'Round Trip: ${widget.flight.fromCode} ⇄ ${widget.flight.toCode}'
        : 'Flight Booking: ${widget.flight.fromCode} to ${widget.flight.toCode}';

    _razorpayService.startPayment(
      amountRupees: grandTotal,
      customerName: widget.passengers.first.fullName,
      customerEmail: widget.contact['email'] ?? 'guest@voyogo.com',
      customerPhone: widget.contact['phone'] ?? '9876543210',
      description: tripDesc,
      onComplete: (PaymentResult result) async {
        if (!result.success) {
          setState(() => _isProcessing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result.message ?? 'Payment failed. Please try again.')),
          );
          return;
        }

        // Issue ticket on Voyogo backend
        final booking = await ref.read(flightProvider.notifier).bookFlight(
          tui: widget.tui,
          flight: widget.flight,
          passengers: widget.passengers,
          contact: widget.contact,
          amount: grandTotal,
          paymentId: result.paymentId ?? 'PAY_${DateTime.now().millisecondsSinceEpoch}',
          orderId: result.orderId ?? 'ORD_${DateTime.now().millisecondsSinceEpoch}',
        );

        if (!mounted) return;
        setState(() => _isProcessing = false);

        if (booking != null) {
          context.go('/flights/ticket', extra: booking);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payment verified! Reconciling ticket with airline...')),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final baseFare = _computeOnwardFare();
    final returnFare = _computeReturnFare();
    final grandTotal = baseFare + returnFare + widget.addonsTotal;

    return Scaffold(
      appBar: AppBar(title: const Text('Review Booking')),
      body: _isProcessing
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Processing payment & issuing live e-ticket...', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Header (matches web "Review Your Flight Details")
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.flight_takeoff, color: Color(0xFF0284C7), size: 22),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Review Your Flight Details',
                                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Please verify your flight itinerary, traveller details and selected addons before payment',
                          style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 14),

                        // Route & Refundable Banner
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F9FF),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFBAE6FD)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.flight.fromCode} → ${widget.flight.toCode} , ${DateFormat('d MMM').format(widget.deptDate)}',
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(0xFF0D3470)),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: widget.flight.isRefundable ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: widget.flight.isRefundable ? const Color(0xFFBBF7D0) : const Color(0xFFFECACA),
                                  ),
                                ),
                                child: Text(
                                  widget.flight.isRefundable ? 'Refundable' : 'Non-Refundable',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: widget.flight.isRefundable ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Airline & Flight Number
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0D3470),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.flight, color: Colors.white, size: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${widget.flight.airlineName}  |  ${widget.flight.flightNumber}',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Specs Grid (Travel Class, Baggage, Stops)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('Travel Class', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                                        const SizedBox(height: 2),
                                        Text(
                                          widget.flight.cabinClass.isNotEmpty ? widget.flight.cabinClass : 'Economy',
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('Stops', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                                        const SizedBox(height: 2),
                                        Text(
                                          widget.flight.stops == 0 ? 'Non-Stop' : '${widget.flight.stops} Stop',
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('Check-In Baggage', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                                        const SizedBox(height: 2),
                                        Text(
                                          widget.flight.baggage.isNotEmpty ? widget.flight.baggage : '15 Kg',
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Cabin Baggage', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                                        SizedBox(height: 2),
                                        Text('7 Kg', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Timeline Box
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(widget.flight.departureTime, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Color(0xFF0F172A))),
                                  Text(DateFormat('EEE, d MMM').format(widget.deptDate), style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                                  const SizedBox(height: 2),
                                  Text(widget.flight.fromCode, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF0D3470))),
                                ],
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: Column(
                                    children: [
                                      Text(widget.flight.duration, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
                                      const SizedBox(height: 4),
                                      const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Expanded(child: Divider(color: Color(0xFFBAE6FD), thickness: 1.5)),
                                          Padding(
                                            padding: EdgeInsets.symmetric(horizontal: 6),
                                            child: Icon(Icons.flight_takeoff, size: 16, color: Color(0xFF0284C7)),
                                          ),
                                          Expanded(child: Divider(color: Color(0xFFBAE6FD), thickness: 1.5)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(widget.flight.arrivalTime, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Color(0xFF0F172A))),
                                  Text(DateFormat('EEE, d MMM').format(widget.deptDate), style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                                  const SizedBox(height: 2),
                                  Text(widget.flight.toCode, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF0D3470))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Return Flight Card (if Round Trip)
                if (widget.returnFlight != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: const Color(0xFF16A34A), borderRadius: BorderRadius.circular(4)),
                                      child: const Text('RETURN', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${widget.returnFlight!.airlineName} • ${widget.returnFlight!.flightNumber}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text('${widget.returnFlight!.fromCode} → ${widget.returnFlight!.toCode}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(widget.returnFlight!.departureTime, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                                  Text(widget.returnFlight!.fromCode, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                                ],
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: Column(
                                    children: [
                                      Text(widget.returnFlight!.duration, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                      const Icon(Icons.arrow_forward, size: 16, color: AppColors.primary),
                                      Text(widget.returnFlight!.stops == 0 ? 'Non-Stop' : '${widget.returnFlight!.stops} Stop', style: const TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(widget.returnFlight!.arrivalTime, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                                  Text(widget.returnFlight!.toCode, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Passenger summary
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Passengers', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary)),
                        const SizedBox(height: 8),
                        ...widget.passengers.map((p) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              const Icon(Icons.person, size: 16, color: AppColors.textSecondary),
                              const SizedBox(width: 8),
                              Text('${p.title} ${p.fullName} (${p.type})', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            ],
                          ),
                        )),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Add-ons summary
                if (widget.addonsTotal > 0)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Selected Add-ons', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary)),
                          const SizedBox(height: 8),
                          if (widget.selectedSeats.isNotEmpty)
                            Text('Seats: ${widget.selectedSeats.join(', ')}', style: const TextStyle(fontSize: 13)),
                          if (widget.selectedMeal != null)
                            Text('Meal: ${widget.selectedMeal}', style: const TextStyle(fontSize: 13)),
                          if (widget.selectedBaggage != null)
                            Text('Baggage: ${widget.selectedBaggage}', style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),

                // Fare Details (matches web /flight/payment)
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Fare Details',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0F172A)),
                            ),
                            Text(
                              '${widget.passengers.length} Traveller${widget.passengers.length > 1 ? 's' : ''}',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF0284C7)),
                            ),
                          ],
                        ),
                        const Divider(height: 24, color: Color(0xFFE2E8F0)),
                        if (widget.returnFlight != null) ...[
                          _fareRow('Onward Fare', currency.format(baseFare)),
                          _fareRow('Return Fare', currency.format(returnFare)),
                        ] else ...[
                          _fareRow('Base Fare', currency.format(baseFare)),
                        ],
                        if (widget.addonsTotal > 0)
                          _fareRow('Addon Services (Baggage / Meals / Seats)', currency.format(widget.addonsTotal)),
                        const Divider(height: 24, color: Color(0xFFE2E8F0)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'TOTAL PAYABLE',
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF64748B)),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  currency.format(grandTotal),
                                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFFBBF7D0)),
                              ),
                              child: const Text(
                                'Guaranteed Fare',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF16A34A)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: _onPayAndBook,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE53935),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            icon: const Icon(Icons.lock_outline, size: 18),
                            label: Text('Pay Securely ${currency.format(grandTotal)}'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Trust Badges
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.verified_user, size: 16, color: Color(0xFF0D3470)),
                            SizedBox(width: 8),
                            Text('100% Safe & Instant Booking', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                          ],
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.confirmation_number_outlined, size: 16, color: Color(0xFF16A34A)),
                            SizedBox(width: 8),
                            Text('Instant E-Ticket Sent to Email & WhatsApp', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _fareRow(String title, String amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: isTotal ? 16 : 14, fontWeight: isTotal ? FontWeight.bold : FontWeight.normal),
            ),
          ),
          const SizedBox(width: 12),
          Text(amount, style: TextStyle(fontSize: isTotal ? 18 : 14, fontWeight: isTotal ? FontWeight.bold : FontWeight.w600, color: isTotal ? AppColors.primary : AppColors.textPrimary)),
        ],
      ),
    );
  }
}
