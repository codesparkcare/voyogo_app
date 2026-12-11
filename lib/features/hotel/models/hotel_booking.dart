class HotelBooking {
  final String bookingRef;
  final String confirmationNumber;
  final String transactionId;
  final String status;
  final String hotelName;
  final String roomType;
  final String checkin;
  final String checkout;
  final double totalAmount;
  final String leadGuest;
  final String voucherUrl;
  final DateTime createdAt;

  HotelBooking({
    required this.bookingRef,
    required this.confirmationNumber,
    required this.transactionId,
    required this.status,
    required this.hotelName,
    required this.roomType,
    required this.checkin,
    required this.checkout,
    required this.totalAmount,
    required this.leadGuest,
    required this.voucherUrl,
    required this.createdAt,
  });

  factory HotelBooking.fromJson(Map<String, dynamic> json) {
    return HotelBooking(
      bookingRef: json['booking_ref'] ?? json['booking_reference'] ?? '',
      confirmationNumber: json['confirmation_number'] ?? '',
      transactionId: json['transaction_id'] ?? '',
      status: json['booking_status'] ?? 'CONFIRMED',
      hotelName: json['hotel_name'] ?? '',
      roomType: json['room_type'] ?? '',
      checkin: json['checkin'] ?? '',
      checkout: json['checkout'] ?? '',
      totalAmount: double.tryParse(json['total_amount']?.toString() ?? '0') ?? 0.0,
      leadGuest: json['lead_guest'] ?? json['lead_guest_name'] ?? '',
      voucherUrl: json['voucher_download'] ?? json['voucher_url'] ?? '',
      createdAt: json['created_at'] != null 
          ? DateTime.tryParse(json['created_at']) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
