import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/flight.dart';
import '../models/paired_itinerary.dart';

class FlightWebSearchResult {
  final String tui;
  final bool isInternational;
  final List<Flight> flights;
  final List<Flight> returnFlights;
  final List<PairedItinerary> pairedItineraries;
  final Map<String, String> airlines;

  const FlightWebSearchResult({
    required this.tui,
    required this.isInternational,
    required this.flights,
    required this.returnFlights,
    required this.pairedItineraries,
    required this.airlines,
  });
}

class FlightWebSearchService {
  static final FlightWebSearchService instance = FlightWebSearchService._();
  FlightWebSearchService._();

  Future<FlightWebSearchResult> searchFlights({
    required String tripType,
    required String fromCode,
    required String toCode,
    String? fromLabel,
    String? toLabel,
    required String departureDate,
    String? returnDate,
    int adults = 1,
    int children = 0,
    int infants = 0,
    String cabinClass = 'Economy',
  }) async {
    final dio = ApiClient().dio;
    final payload = <String, dynamic>{
      'tripType': tripType,
      'from_city': fromLabel ?? fromCode,
      'to_city': toLabel ?? toCode,
      'from_code': fromCode.toUpperCase(),
      'to_code': toCode.toUpperCase(),
      'departure_date': departureDate,
      if (returnDate != null && returnDate.isNotEmpty) 'return_date': returnDate,
      'adults': adults,
      'children': children,
      'infants': infants,
      'cabin_class': cabinClass,
    };

    final res = await dio.post<String>(
      '${ApiEndpoints.baseUrl}/flight/search',
      data: payload,
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        responseType: ResponseType.plain,
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 20),
        headers: const {
          'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
        },
      ),
    );

    final html = res.data ?? '';
    return parseSearchHtml(html, tripType: tripType, cabinClass: cabinClass);
  }

  static FlightWebSearchResult parseSearchHtml(
    String html, {
    required String tripType,
    String cabinClass = 'Economy',
  }) {
    final airlines = <String, String>{};
    String tui = '';
    bool isInternational = false;

    final queryJson = _extractJsJson(html, 'rtSearchQuery');
    if (queryJson is Map) {
      tui = (queryJson['tui'] ?? '').toString();
      final fareType = (queryJson['fare_type'] ?? '').toString().toUpperCase();
      if (fareType == 'RS' || fareType == 'IM') {
        isInternational = true;
      }
    }

    final pairedItineraries = <PairedItinerary>[];
    final pairedJson = _extractJsJson(html, 'pairedIntlData');
    if (pairedJson is List) {
      for (final raw in pairedJson) {
        if (raw is Map) {
          final card = PairedItinerary.fromJson(Map<String, dynamic>.from(raw));
          if (card.onwardOptions.isEmpty || card.returnOptions.isEmpty) continue;
          pairedItineraries.add(card);
          if (card.airlineCode.isNotEmpty) airlines[card.airlineCode] = card.airlineName;
          if (card.returnAirlineCode.isNotEmpty) {
            airlines[card.returnAirlineCode] = card.returnAirlineName;
          }
          if (tui.isEmpty && card.tui.isNotEmpty) tui = card.tui;
        }
      }
      if (pairedItineraries.isNotEmpty) isInternational = true;
    }

    final onwardFlights = <Flight>[];
    final onwardJson = _extractJsJson(html, 'onwardData');
    if (onwardJson is List) {
      for (final raw in onwardJson) {
        if (raw is Map) {
          final f = Flight.fromJson(Map<String, dynamic>.from(raw), isTotalGroupFare: true);
          if (f.price > 0) {
            onwardFlights.add(f);
            airlines[f.airlineCode] = f.airlineName;
            if (tui.isEmpty && f.tui.isNotEmpty) tui = f.tui;
          }
        }
      }
    }

    final returnFlights = <Flight>[];
    final returnJson = _extractJsJson(html, 'returnData');
    if (returnJson is List) {
      for (final raw in returnJson) {
        if (raw is Map) {
          final f = Flight.fromJson(Map<String, dynamic>.from(raw), isTotalGroupFare: true);
          if (f.price > 0) {
            returnFlights.add(f);
            airlines[f.airlineCode] = f.airlineName;
          }
        }
      }
    }

    // One-Way & Multi-City results are rendered inside .f-card / flight/review forms
    if (onwardFlights.isEmpty && pairedItineraries.isEmpty) {
      final parsedOneWay = _parseOneWayForms(html, defaultCabinClass: cabinClass);
      for (final f in parsedOneWay) {
        onwardFlights.add(f);
        airlines[f.airlineCode] = f.airlineName;
        if (tui.isEmpty && f.tui.isNotEmpty) tui = f.tui;
      }
      if (html.contains('name="is_international" value="1"')) {
        isInternational = true;
      }
    }

    return FlightWebSearchResult(
      tui: tui,
      isInternational: isInternational,
      flights: onwardFlights,
      returnFlights: returnFlights,
      pairedItineraries: pairedItineraries,
      airlines: airlines,
    );
  }

  static dynamic _extractJsJson(String html, String varName) {
    final startRegex = RegExp('const\\s+$varName\\s*=\\s*');
    final match = startRegex.firstMatch(html);
    if (match == null) return null;

    var idx = match.end;
    while (idx < html.length && html[idx].trim().isEmpty) {
      idx++;
    }
    if (idx >= html.length) return null;

    final openChar = html[idx];
    if (openChar != '[' && openChar != '{') return null;
    final closeChar = openChar == '[' ? ']' : '}';

    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var i = idx; i < html.length; i++) {
      final ch = html[i];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (inString) {
        if (ch == r'\') {
          escaped = true;
        } else if (ch == '"') {
          inString = false;
        }
        continue;
      }
      if (ch == '"') {
        inString = true;
      } else if (ch == openChar) {
        depth++;
      } else if (ch == closeChar) {
        depth--;
        if (depth == 0) {
          final raw = html.substring(idx, i + 1);
          try {
            return jsonDecode(raw);
          } catch (_) {
            return null;
          }
        }
      }
    }
    return null;
  }

  static List<Flight> _parseOneWayForms(String html, {required String defaultCabinClass}) {
    final results = <Flight>[];
    final formMatches = RegExp(
      r'<form[^>]+action="[^"]*flight/review"[^>]*>(.*?)</form>',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(html);

    final inputRegex = RegExp(
      r'''<input[^>]+name="([^"]+)"[^>]*value="([^"]*)"''',
      caseSensitive: false,
    );

    // Also inspect seats left inside each flight_card_N block if available
    final seatMatches = RegExp(
      r'id="flight_card_(\d+)"(.*?)<form[^>]+flight/review',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(html);
    final seatsByIndex = <int, int>{};
    for (final sm in seatMatches) {
      final cardIdx = int.tryParse(sm.group(1) ?? '');
      final preForm = sm.group(2) ?? '';
      final seatMatch = RegExp(r'(\d+)\s*Left').firstMatch(preForm);
      if (cardIdx != null && seatMatch != null) {
        final s = int.tryParse(seatMatch.group(1) ?? '');
        if (s != null) seatsByIndex[cardIdx] = s;
      }
    }

    int cardCounter = 0;
    for (final fm in formMatches) {
      final body = fm.group(1) ?? '';
      if (!body.contains('name="flight_number"')) continue;

      final fields = <String, String>{};
      for (final im in inputRegex.allMatches(body)) {
        final name = im.group(1) ?? '';
        final val = _unescapeHtml(im.group(2) ?? '');
        fields[name] = val;
      }

      final price = double.tryParse(fields['price'] ?? '0') ?? 0.0;
      if (price <= 0) {
        cardCounter++;
        continue;
      }

      final fn = fields['flight_number'] ?? '';
      final airlineCode = fn.contains('-')
          ? fn.split('-').first.trim().toUpperCase()
          : (fields['flight_index']?.split('|').first.trim().toUpperCase() ?? '6E');

      List<dynamic> segments = const [];
      try {
        if ((fields['segments'] ?? '').isNotEmpty) {
          segments = jsonDecode(fields['segments']!) as List<dynamic>;
        }
      } catch (_) {}

      List<dynamic> connections = const [];
      try {
        if ((fields['connections'] ?? '').isNotEmpty) {
          connections = jsonDecode(fields['connections']!) as List<dynamic>;
        }
      } catch (_) {}

      final tuiVal = fields['tui'] ?? fields['flight_id'] ?? '';
      results.add(
        Flight(
          flightId: tuiVal,
          airlineCode: airlineCode.isNotEmpty ? airlineCode : '6E',
          airlineName: fields['airline_name'] ?? 'Airline',
          airlineLogo: fields['airline_logo'] ?? '',
          flightNumber: fn,
          aircraftType: (fields['aircraft'] ?? '').isNotEmpty ? fields['aircraft']! : 'Airbus A320',
          fromCode: (fields['from_code'] ?? '').toUpperCase(),
          toCode: (fields['to_code'] ?? '').toUpperCase(),
          departureTime: fields['departure_time'] ?? '',
          arrivalTime: fields['arrival_time'] ?? '',
          departureDate: fields['departure_date'] ?? '',
          arrivalDate: fields['arrival_date'] ?? '',
          duration: fields['duration'] ?? '',
          stops: int.tryParse(fields['stops'] ?? '0') ?? 0,
          via: fields['via'] ?? '',
          price: price,
          netFare: price * 0.9,
          isRefundable: fields['is_refundable'] == '1' || fields['refundable'] == '1',
          index: fields['flight_index'] ?? '',
          fareType: fields['tripType'] == 'roundtrip' ? 'RT' : 'ON',
          cabinClass: (fields['cabin_class'] ?? '').isNotEmpty ? fields['cabin_class']! : defaultCabinClass,
          baggage: fields['baggage'] ?? '',
          seatsLeft: seatsByIndex[cardCounter],
          isTotalGroupFare: true,
          tui: tuiVal,
          segments: segments,
          connections: connections,
        ),
      );
      cardCounter++;
    }

    return results;
  }

  static String _unescapeHtml(String input) {
    return input
        .replaceAll('&quot;', '"')
        .replaceAll('&#039;', "'")
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
  }
}
