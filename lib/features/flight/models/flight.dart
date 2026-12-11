class Flight {
  final String flightId;
  final String airlineCode;
  final String airlineName;
  final String airlineLogo;
  final String flightNumber;
  final String aircraftType;
  final String fromCode;
  final String toCode;
  final String departureTime;
  final String arrivalTime;
  final String departureDate;
  final String arrivalDate;
  final String duration;
  final int stops;
  final String via;
  final double price;
  final double netFare;
  final bool isRefundable;
  final String index;
  final String fareType;
  final String cabinClass;
  final String baggage;
  final String cabinBaggage;
  final int? seatsLeft;
  final bool isTotalGroupFare;
  final String tui;
  final List<dynamic> segments;
  final List<dynamic> connections;

  const Flight({
    required this.flightId,
    required this.airlineCode,
    required this.airlineName,
    this.airlineLogo = '',
    required this.flightNumber,
    required this.aircraftType,
    required this.fromCode,
    required this.toCode,
    required this.departureTime,
    required this.arrivalTime,
    this.departureDate = '',
    this.arrivalDate = '',
    required this.duration,
    required this.stops,
    this.via = '',
    required this.price,
    required this.netFare,
    required this.isRefundable,
    required this.index,
    required this.fareType,
    required this.cabinClass,
    this.baggage = '',
    this.cabinBaggage = '7 Kg',
    this.seatsLeft,
    this.isTotalGroupFare = false,
    this.tui = '',
    this.segments = const [],
    this.connections = const [],
  });

  bool get isNextDay {
    if (departureDate.isEmpty || arrivalDate.isEmpty) return false;
    return arrivalDate.compareTo(departureDate) > 0;
  }

  int get durationMinutes {
    final m = RegExp(r'(?:(\d+)\s*h)?\s*(?:(\d+)\s*m)?', caseSensitive: false)
        .firstMatch(duration);
    if (m == null) return 120;
    final h = int.tryParse(m.group(1) ?? '0') ?? 0;
    final mins = int.tryParse(m.group(2) ?? '0') ?? 0;
    final total = (h * 60) + mins;
    return total > 0 ? total : 120;
  }

  String get displayBaggage {
    final b = baggage.trim();
    if (b.isEmpty || b.toUpperCase() == 'N') return 'As per Airline';
    return b;
  }

  factory Flight.fromJson(Map<String, dynamic> json, {bool isTotalGroupFare = false}) {
    final rawFlightNum = (json['flight_number'] ?? json['FlightNumber'] ?? '').toString().trim();
    var code = (json['airline_code'] ?? json['AirlineCode'] ?? '').toString().trim().toUpperCase();
    if (code.isEmpty && rawFlightNum.contains('-')) {
      code = rawFlightNum.split('-').first.trim().toUpperCase();
    }
    if (code.isEmpty) code = '6E';

    final priceVal = (json['price'] as num?)?.toDouble() ??
        (json['Price'] as num?)?.toDouble() ??
        double.tryParse((json['price'] ?? json['Price'] ?? '0').toString()) ??
        0.0;
    final netVal = (json['net_fare'] as num?)?.toDouble() ??
        (json['base_fare'] as num?)?.toDouble() ??
        (priceVal * 0.9);

    final rawRef = json['is_refundable'] ?? json['refundable'] ?? json['Refundable'];
    final isRef = rawRef == true ||
        rawRef == 1 ||
        rawRef?.toString() == '1' ||
        rawRef?.toString().toLowerCase() == 'true';

    final rawStops = json['stops'] ?? json['Stops'];
    final parsedStops = (rawStops is num)
        ? rawStops.toInt()
        : (int.tryParse(rawStops?.toString() ?? '0') ?? 0);

    final rawSeats = json['seats_left'] ?? json['SeatsLeft'];
    final parsedSeats = rawSeats is num
        ? rawSeats.toInt()
        : int.tryParse(rawSeats?.toString() ?? '');

    final tuiVal = (json['tui'] ?? json['ResultID'] ?? json['flight_id'] ?? '').toString();

    return Flight(
      flightId: (json['flight_id'] ?? json['ResultID'] ?? tuiVal).toString(),
      airlineCode: code,
      airlineName: (json['airline_name'] ?? json['AirlineName'] ?? 'Airline').toString(),
      airlineLogo: (json['airline_logo'] ?? json['AirlineLogo'] ?? '').toString(),
      flightNumber: rawFlightNum,
      aircraftType: (json['aircraft_type'] ?? json['Aircraft'] ?? 'Airbus A320').toString(),
      fromCode: (json['from_code'] ?? json['FromCode'] ?? '').toString().toUpperCase(),
      toCode: (json['to_code'] ?? json['ToCode'] ?? '').toString().toUpperCase(),
      departureTime: (json['departure_time'] ?? json['DepartureTime'] ?? '').toString(),
      arrivalTime: (json['arrival_time'] ?? json['ArrivalTime'] ?? '').toString(),
      departureDate: (json['departure_date'] ?? json['DepartureDate'] ?? '').toString(),
      arrivalDate: (json['arrival_date'] ?? json['ArrivalDate'] ?? '').toString(),
      duration: (json['duration'] ?? json['Duration'] ?? '').toString(),
      stops: parsedStops,
      via: (json['via'] ?? json['Via'] ?? '').toString(),
      price: priceVal,
      netFare: netVal,
      isRefundable: isRef,
      index: (json['index'] ?? json['flight_index'] ?? json['FlightIndex'] ?? '').toString(),
      fareType: (json['fare_type'] ?? 'ON').toString(),
      cabinClass: (json['cabin_class'] ?? 'Economy').toString(),
      baggage: (json['baggage'] ?? json['Baggage'] ?? '').toString(),
      cabinBaggage: (json['cabin_baggage'] ?? json['CabinBaggage'] ?? '7 Kg').toString(),
      seatsLeft: parsedSeats,
      isTotalGroupFare: isTotalGroupFare || json['is_total_group_fare'] == true,
      tui: tuiVal,
      segments: (json['segments'] as List?) ?? const [],
      connections: (json['connections'] as List?) ?? const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'flight_id': flightId,
      'airline_code': airlineCode,
      'airline_name': airlineName,
      'airline_logo': airlineLogo,
      'flight_number': flightNumber,
      'aircraft_type': aircraftType,
      'from_code': fromCode,
      'to_code': toCode,
      'departure_time': departureTime,
      'arrival_time': arrivalTime,
      'departure_date': departureDate,
      'arrival_date': arrivalDate,
      'duration': duration,
      'stops': stops,
      'via': via,
      'price': price,
      'net_fare': netFare,
      'is_refundable': isRefundable,
      'index': index,
      'fare_type': fareType,
      'cabin_class': cabinClass,
      'baggage': baggage,
      'cabin_baggage': cabinBaggage,
      'seats_left': seatsLeft,
      'is_total_group_fare': isTotalGroupFare,
      'tui': tui,
      'segments': segments,
      'connections': connections,
    };
  }
}
