import 'flight.dart';
import 'passenger.dart';

class FlightBooking {
  final String bookingRef;
  final String pnr;
  final String transactionId;
  final String status;
  final double totalAmount;
  final String paymentId;
  final Flight? flightDetails;
  final List<Passenger> passengers;
  final String ticketUrl;
  final DateTime createdAt;

  FlightBooking({
    required this.bookingRef,
    required this.pnr,
    required this.transactionId,
    required this.status,
    required this.totalAmount,
    required this.paymentId,
    this.flightDetails,
    this.passengers = const [],
    required this.ticketUrl,
    required this.createdAt,
  });

  factory FlightBooking.fromJson(Map<String, dynamic> json) {
    var rawPax = json['passengers'];
    List<Passenger> paxList = [];
    if (rawPax is List) {
      paxList = rawPax.map((p) => Passenger.fromJson(Map<String, dynamic>.from(p))).toList();
    }

    Flight? flight;
    if (json['flight_details'] is Map) {
      flight = Flight.fromJson(Map<String, dynamic>.from(json['flight_details']));
    }

    return FlightBooking(
      bookingRef: json['booking_ref'] ?? '',
      pnr: json['pnr'] ?? '',
      transactionId: json['transaction_id'] ?? '',
      status: json['booking_status'] ?? 'CONFIRMED',
      totalAmount: double.tryParse(json['total_amount']?.toString() ?? '0') ?? 0.0,
      paymentId: json['payment_id'] ?? '',
      flightDetails: flight,
      passengers: paxList,
      ticketUrl: json['ticket_download'] ?? (json['ticket_url'] ?? ''),
      createdAt: json['created_at'] != null 
          ? DateTime.tryParse(json['created_at']) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
