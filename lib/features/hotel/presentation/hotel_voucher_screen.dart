import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/widgets/voyogo_header.dart';
import '../models/hotel_booking.dart';

class HotelVoucherScreen extends StatelessWidget {
  final HotelBooking booking;

  const HotelVoucherScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Column(
        children: [
          const VoyogoHeader(
            showBackButton: true,
          ),

          // Main Voucher Content (Matching hotel_confirmation.php)
          Expanded(
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  // Confirmation Status Banner
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 36),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Hotel Booking Confirmed!', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF16A34A))),
                              Text('Voucher ID: ${booking.confirmationNumber}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Voucher Card (Matching #printableVoucher in hotel_confirmation.php)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                      boxShadow: const [BoxShadow(color: Color(0x0C000000), blurRadius: 10, offset: Offset(0, 4))],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header Banner Gradient
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF09204B), Color(0xFFFA3A3A)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Voyogo Hotel Voucher', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                                  Text('Ref: ${booking.confirmationNumber}', style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12)),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF16A34A),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text('CONFIRMED', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w900)),
                              ),
                            ],
                          ),
                        ),

                        // Hotel Details Section
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(booking.hotelName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF09204B))),
                              const SizedBox(height: 4),
                              Text(booking.roomType, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0D3470))),
                              const SizedBox(height: 8),

                              const Divider(height: 1),
                              const SizedBox(height: 12),

                              // Check-in & Check-out Row
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('CHECK-IN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                                      const SizedBox(height: 2),
                                      Text(booking.checkin, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                                      const Text('From 2:00 PM', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      const Text('CHECK-OUT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                                      const SizedBox(height: 2),
                                      Text(booking.checkout, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                                      const Text('Until 11:00 AM', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                    ],
                                  ),
                                ],
                              ),

                              const SizedBox(height: 14),
                              const Divider(height: 1),
                              const SizedBox(height: 12),

                              // Guest & Payment Info
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('LEAD GUEST', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                                      const SizedBox(height: 2),
                                      Text(booking.leadGuest, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      const Text('TOTAL PAID', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                                      const SizedBox(height: 2),
                                      Text(currency.format(booking.totalAmount), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF16A34A))),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Check-in Instructions Box
                        Container(
                          padding: const EdgeInsets.all(14),
                          color: const Color(0xFFF8FAFC),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text('Important Check-in Instructions:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                              SizedBox(height: 4),
                              Text('• Please present a valid Government Photo ID at the time of check-in.', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                              Text('• Primary guest must be at least 18 years of age.', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Actions: Download PDF, Share, Back to Search
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF0D3470)),
                            foregroundColor: const Color(0xFF0D3470),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.share, size: 16),
                          label: const Text('Share Voucher', style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: () {
                            Share.share('My Voyogo Hotel Booking at ${booking.hotelName} (Confirmation: ${booking.confirmationNumber})');
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0D3470),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.picture_as_pdf, size: 16),
                          label: const Text('Save PDF', style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Downloading hotel voucher PDF...')),
                            );
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      icon: const Icon(Icons.home, color: Color(0xFF0D3470)),
                      label: const Text('Back to Home', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D3470))),
                      onPressed: () => context.go('/'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
    );
  }


}
