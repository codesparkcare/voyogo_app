import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/widgets/voyogo_header.dart';
import '../models/hotel.dart';
import '../models/room.dart';

class HotelGuestScreen extends StatefulWidget {
  final Hotel hotel;
  final HotelRoom room;
  final DateTime checkin;
  final DateTime checkout;
  final int rooms;
  final int adults;
  final int children;

  const HotelGuestScreen({
    super.key,
    required this.hotel,
    required this.room,
    required this.checkin,
    required this.checkout,
    required this.rooms,
    required this.adults,
    required this.children,
  });

  @override
  State<HotelGuestScreen> createState() => _HotelGuestScreenState();
}

class _HotelGuestScreenState extends State<HotelGuestScreen> {
  final _formKey = GlobalKey<FormState>();

  String _title = 'Mr';
  final TextEditingController _firstNameCtrl = TextEditingController(text: 'Rahul');
  final TextEditingController _lastNameCtrl = TextEditingController(text: 'Sharma');
  final TextEditingController _emailCtrl = TextEditingController(text: 'rahul.sharma@example.com');
  final TextEditingController _phoneCtrl = TextEditingController(text: '9876543210');
  final TextEditingController _specialReqCtrl = TextEditingController(text: 'Non-smoking room, high floor');

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _specialReqCtrl.dispose();
    super.dispose();
  }

  void _onProceedToReview() {
    if (_formKey.currentState?.validate() ?? false) {
      context.push('/hotels/review', extra: {
        'hotel': widget.hotel,
        'room': widget.room,
        'checkin': widget.checkin,
        'checkout': widget.checkout,
        'rooms': widget.rooms,
        'adults': widget.adults,
        'children': widget.children,
        'leadGuest': {
          'title': _title,
          'first_name': _firstNameCtrl.text.trim(),
          'last_name': _lastNameCtrl.text.trim(),
          'email': _emailCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'special_requests': _specialReqCtrl.text.trim(),
        },
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final nights = widget.checkout.difference(widget.checkin).inDays;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Column(
        children: [
          const VoyogoHeader(
            showBackButton: true,
          ),

          // Form
          Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Hotel Brief Summary Card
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
                          Text(widget.hotel.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0D3470))),
                          const SizedBox(height: 2),
                          Text('${widget.room.roomType} • ${widget.room.boardType}', style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
                          const SizedBox(height: 6),
                          Text(
                            '${DateFormat('d MMM').format(widget.checkin)} - ${DateFormat('d MMM yyyy').format(widget.checkout)} ($nights Nights, ${widget.rooms} Room)',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Primary Guest Info Form Card
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Primary Guest Information', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0D3470))),
                          const SizedBox(height: 4),
                          const Text('Please enter names as per Government ID', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                          const SizedBox(height: 14),

                          // Title, First Name, Last Name
                          Row(
                            children: [
                              SizedBox(
                                width: 90,
                                child: DropdownButtonFormField<String>(
                                  value: _title,
                                  decoration: InputDecoration(
                                    labelText: 'Title',
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                  ),
                                  items: ['Mr', 'Mrs', 'Ms'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                                  onChanged: (val) => setState(() => _title = val ?? 'Mr'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _firstNameCtrl,
                                  decoration: InputDecoration(
                                    labelText: 'First Name',
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  ),
                                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _lastNameCtrl,
                            decoration: InputDecoration(
                              labelText: 'Last Name',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            ),
                            validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Contact Details Card
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Contact Information', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0D3470))),
                          const SizedBox(height: 4),
                          const Text('Your booking voucher & confirmation will be sent here', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                          const SizedBox(height: 14),

                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: 'Email Address',
                              prefixIcon: const Icon(Icons.email_outlined),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            ),
                            validator: (v) => (v == null || !v.contains('@')) ? 'Valid email required' : null,
                          ),

                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: 'Mobile Number (+91)',
                              prefixIcon: const Icon(Icons.phone_outlined),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            ),
                            validator: (v) => (v == null || v.length < 10) ? '10-digit mobile required' : null,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Special Requests
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Special Requests (Optional)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF0D3470))),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _specialReqCtrl,
                            maxLines: 2,
                            decoration: InputDecoration(
                              hintText: 'e.g. Non-smoking room, high floor, early check-in (subject to availability)',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Proceed Button
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0D3470),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: _onProceedToReview,
                        child: const Text('PROCEED TO REVIEW →', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
    );
  }


}
