import 'flight.dart';

class PairedLegOption {
  final String optKey;
  final String flightNumber;
  final String airlineCode;
  final String airlineName;
  final String airlineLogo;
  final String fromCode;
  final String toCode;
  final String departureTime;
  final String arrivalTime;
  final String departureDate;
  final String arrivalDate;
  final String duration;
  final int stops;
  final String via;
  final String baggage;
  final String aircraft;
  final String departureTerminal;
  final String arrivalTerminal;
  final String flightIndex;
  final String tui;
  final List<dynamic> segments;
  final List<dynamic> connections;

  const PairedLegOption({
    required this.optKey,
    required this.flightNumber,
    required this.airlineCode,
    required this.airlineName,
    required this.airlineLogo,
    required this.fromCode,
    required this.toCode,
    required this.departureTime,
    required this.arrivalTime,
    required this.departureDate,
    required this.arrivalDate,
    required this.duration,
    required this.stops,
    required this.via,
    required this.baggage,
    required this.aircraft,
    required this.departureTerminal,
    required this.arrivalTerminal,
    required this.flightIndex,
    required this.tui,
    this.segments = const [],
    this.connections = const [],
  });

  bool get isNextDay =>
      departureDate.isNotEmpty &&
      arrivalDate.isNotEmpty &&
      arrivalDate.compareTo(departureDate) > 0;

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

  factory PairedLegOption.fromJson(Map<String, dynamic> json) {
    final rawStops = json['stops'];
    return PairedLegOption(
      optKey: (json['opt_key'] ?? '').toString(),
      flightNumber: (json['flight_number'] ?? '').toString(),
      airlineCode: (json['airline_code'] ?? '').toString().toUpperCase(),
      airlineName: (json['airline_name'] ?? 'Airline').toString(),
      airlineLogo: (json['airline_logo'] ?? '').toString(),
      fromCode: (json['from_code'] ?? '').toString().toUpperCase(),
      toCode: (json['to_code'] ?? '').toString().toUpperCase(),
      departureTime: (json['departure_time'] ?? '').toString(),
      arrivalTime: (json['arrival_time'] ?? '').toString(),
      departureDate: (json['departure_date'] ?? '').toString(),
      arrivalDate: (json['arrival_date'] ?? '').toString(),
      duration: (json['duration'] ?? '').toString(),
      stops: rawStops is num ? rawStops.toInt() : (int.tryParse(rawStops?.toString() ?? '0') ?? 0),
      via: (json['via'] ?? '').toString(),
      baggage: (json['baggage'] ?? '').toString(),
      aircraft: (json['aircraft'] ?? '').toString(),
      departureTerminal: (json['departure_terminal'] ?? '').toString(),
      arrivalTerminal: (json['arrival_terminal'] ?? '').toString(),
      flightIndex: (json['flight_index'] ?? '').toString(),
      tui: (json['tui'] ?? '').toString(),
      segments: (json['segments'] as List?) ?? const [],
      connections: (json['connections'] as List?) ?? const [],
    );
  }

  Flight toFlight({
    required double allocatedPrice,
    required double netPrice,
    required bool isRefundable,
    required String cabinClass,
    required String fareType,
    String? overrideIndex,
    String? overrideTui,
  }) {
    final resolvedTui = (overrideTui != null && overrideTui.isNotEmpty) ? overrideTui : tui;
    final resolvedIndex = (overrideIndex != null && overrideIndex.isNotEmpty) ? overrideIndex : flightIndex;
    return Flight(
      flightId: resolvedTui,
      airlineCode: airlineCode,
      airlineName: airlineName,
      airlineLogo: airlineLogo,
      flightNumber: flightNumber,
      aircraftType: aircraft.isNotEmpty ? aircraft : 'Airbus A320',
      fromCode: fromCode,
      toCode: toCode,
      departureTime: departureTime,
      arrivalTime: arrivalTime,
      departureDate: departureDate,
      arrivalDate: arrivalDate,
      duration: duration,
      stops: stops,
      via: via,
      price: allocatedPrice,
      netFare: netPrice,
      isRefundable: isRefundable,
      index: resolvedIndex,
      fareType: fareType,
      cabinClass: cabinClass,
      baggage: baggage,
      seatsLeft: null,
      isTotalGroupFare: true,
      tui: resolvedTui,
      segments: segments,
      connections: connections,
    );
  }
}

class ValidPairMeta {
  final double pairGross;
  final double pairNet;
  final double allocOnwardGross;
  final double allocReturnGross;
  final double spOnwardAmount;
  final double spReturnAmount;
  final String onwardIndex;
  final String returnIndex;
  final String tui;
  final String returnTui;

  const ValidPairMeta({
    required this.pairGross,
    required this.pairNet,
    required this.allocOnwardGross,
    required this.allocReturnGross,
    required this.spOnwardAmount,
    required this.spReturnAmount,
    required this.onwardIndex,
    required this.returnIndex,
    required this.tui,
    required this.returnTui,
  });

  factory ValidPairMeta.fromJson(Map<String, dynamic> json) {
    double numVal(String k) => (json[k] as num?)?.toDouble() ?? double.tryParse((json[k] ?? '0').toString()) ?? 0.0;
    return ValidPairMeta(
      pairGross: numVal('pair_gross'),
      pairNet: numVal('pair_net'),
      allocOnwardGross: numVal('alloc_onward_gross'),
      allocReturnGross: numVal('alloc_return_gross'),
      spOnwardAmount: numVal('sp_onward_amount'),
      spReturnAmount: numVal('sp_return_amount'),
      onwardIndex: (json['onward_index'] ?? '').toString(),
      returnIndex: (json['return_index'] ?? '').toString(),
      tui: (json['tui'] ?? '').toString(),
      returnTui: (json['return_tui'] ?? '').toString(),
    );
  }
}

class PairedItinerary {
  final String cardId;
  final String searchFareType; // 'RS' or 'RT'
  final bool isMultiAirline;
  final String airlineCode;
  final String airlineName;
  final String airlineLogo;
  final String returnAirlineCode;
  final String returnAirlineName;
  final String returnAirlineLogo;
  final double pairGross;
  final double pairNet;
  final bool isRefundable;
  final String notice;
  final String tui;
  final String returnTui;
  final List<PairedLegOption> onwardOptions;
  final List<PairedLegOption> returnOptions;
  final Map<String, ValidPairMeta> validPairs;
  final int maxStops;
  final List<String> allVias;
  final int totalDurationMins;

  const PairedItinerary({
    required this.cardId,
    required this.searchFareType,
    required this.isMultiAirline,
    required this.airlineCode,
    required this.airlineName,
    required this.airlineLogo,
    required this.returnAirlineCode,
    required this.returnAirlineName,
    required this.returnAirlineLogo,
    required this.pairGross,
    required this.pairNet,
    required this.isRefundable,
    required this.notice,
    required this.tui,
    required this.returnTui,
    required this.onwardOptions,
    required this.returnOptions,
    required this.validPairs,
    required this.maxStops,
    required this.allVias,
    required this.totalDurationMins,
  });

  double get bestValueScore => pairGross + (totalDurationMins * 4.0);

  String get defaultNotice {
    if (notice.trim().isNotEmpty) return notice.trim();
    if (!isMultiAirline) {
      return 'Business/Visit/Tourist Visa Holders Are Required To Issue Single Return Ticket On Same Airline Only.';
    }
    return 'Multi-Airline Combination (2 separate airline components). Please verify transit & visa requirements.';
  }

  ValidPairMeta resolvePair(String onwardOptKey, String returnOptKey) {
    final direct = validPairs['$onwardOptKey||$returnOptKey'];
    if (direct != null) return direct;
    for (final entry in validPairs.entries) {
      if (entry.key.startsWith('$onwardOptKey||') || entry.key.endsWith('||$returnOptKey')) {
        return entry.value;
      }
    }
    if (validPairs.isNotEmpty) return validPairs.values.first;

    final halfGross = (pairGross / 2).roundToDouble();
    final halfNet = (pairNet / 2).roundToDouble();
    final oFirst = onwardOptions.isNotEmpty ? onwardOptions.first : null;
    final rFirst = returnOptions.isNotEmpty ? returnOptions.first : null;
    return ValidPairMeta(
      pairGross: pairGross,
      pairNet: pairNet,
      allocOnwardGross: halfGross,
      allocReturnGross: pairGross - halfGross,
      spOnwardAmount: halfNet,
      spReturnAmount: pairNet - halfNet,
      onwardIndex: oFirst?.flightIndex ?? '',
      returnIndex: rFirst?.flightIndex ?? '',
      tui: oFirst?.tui ?? tui,
      returnTui: rFirst?.tui ?? returnTui,
    );
  }

  factory PairedItinerary.fromJson(Map<String, dynamic> json) {
    final rawOnward = (json['onward_options'] as List?) ?? const [];
    final rawReturn = (json['return_options'] as List?) ?? const [];
    final rawValid = (json['valid_pairs'] as Map?) ?? const {};

    final onward = rawOnward
        .map((e) => PairedLegOption.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final ret = rawReturn
        .map((e) => PairedLegOption.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final validMap = <String, ValidPairMeta>{};
    rawValid.forEach((k, v) {
      if (v is Map) {
        validMap[k.toString()] = ValidPairMeta.fromJson(Map<String, dynamic>.from(v));
      }
    });

    final oDur = onward.isNotEmpty ? onward.first.durationMinutes : 120;
    final rDur = ret.isNotEmpty ? ret.first.durationMinutes : 120;
    final rawDur = (json['total_duration_mins'] as num?)?.toInt();

    return PairedItinerary(
      cardId: (json['card_id'] ?? '').toString(),
      searchFareType: (json['search_fare_type'] ?? 'RS').toString().toUpperCase(),
      isMultiAirline: json['is_multi_airline'] == true,
      airlineCode: (json['airline_code'] ?? '').toString().toUpperCase(),
      airlineName: (json['airline_name'] ?? 'Airline').toString(),
      airlineLogo: (json['airline_logo'] ?? '').toString(),
      returnAirlineCode: (json['return_airline_code'] ?? json['airline_code'] ?? '').toString().toUpperCase(),
      returnAirlineName: (json['return_airline_name'] ?? json['airline_name'] ?? 'Airline').toString(),
      returnAirlineLogo: (json['return_airline_logo'] ?? json['airline_logo'] ?? '').toString(),
      pairGross: (json['pair_gross'] as num?)?.toDouble() ?? 0.0,
      pairNet: (json['pair_net'] as num?)?.toDouble() ?? 0.0,
      isRefundable: json['refundable'] == true,
      notice: (json['notice'] ?? '').toString(),
      tui: (json['tui'] ?? '').toString(),
      returnTui: (json['return_tui'] ?? json['tui'] ?? '').toString(),
      onwardOptions: onward,
      returnOptions: ret,
      validPairs: validMap,
      maxStops: (json['max_stops'] as num?)?.toInt() ?? (json['stops'] as num?)?.toInt() ?? 0,
      allVias: ((json['all_vias'] as List?) ?? const []).map((e) => e.toString()).toList(),
      totalDurationMins: rawDur != null && rawDur > 0 ? rawDur : (oDur + rDur),
    );
  }
}
