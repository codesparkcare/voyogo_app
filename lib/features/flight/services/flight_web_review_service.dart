import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/flight.dart';

class FarePolicyRow {
  final String timeframe;
  final String cancellationFee;
  final String dateChangeFee;

  const FarePolicyRow({
    required this.timeframe,
    required this.cancellationFee,
    required this.dateChangeFee,
  });
}

class FareTierOption {
  final String key; // Value | Classic | Flex
  final String name;
  final String subName;
  final double pricePerPax;
  final double deltaPerPax;
  final String checkedBaggage;
  final String cabinBaggage;
  final String cancellationText;
  final String changeText;
  final String seatText;
  final String mealText;
  final String badge;

  const FareTierOption({
    required this.key,
    required this.name,
    this.subName = '',
    required this.pricePerPax,
    this.deltaPerPax = 0,
    required this.checkedBaggage,
    required this.cabinBaggage,
    required this.cancellationText,
    required this.changeText,
    required this.seatText,
    required this.mealText,
    this.badge = '',
  });
}

class TaxLineItem {
  final String name;
  final double amount;

  const TaxLineItem({required this.name, required this.amount});
}

class FlightReviewRevalidation {
  final String tui;
  final double baseFare;
  final double taxes;
  final double totalAmount;
  final double displayDiscount;
  final bool fareUpdated;
  final double? oldFare;
  final double? newFare;
  final String? fareChangeMsg;
  final String? aircraft;
  final String? checkinBaggage;
  final String? cabinBaggage;
  final List<TaxLineItem> itemizedTaxes;
  final List<FarePolicyRow> cancellationPolicy;
  final List<FareTierOption> onwardTiers;
  final List<FareTierOption> returnTiers;

  const FlightReviewRevalidation({
    required this.tui,
    required this.baseFare,
    required this.taxes,
    required this.totalAmount,
    this.displayDiscount = 18,
    this.fareUpdated = false,
    this.oldFare,
    this.newFare,
    this.fareChangeMsg,
    this.aircraft,
    this.checkinBaggage,
    this.cabinBaggage,
    this.itemizedTaxes = const [],
    this.cancellationPolicy = const [],
    this.onwardTiers = const [],
    this.returnTiers = const [],
  });
}

class FlightWebReviewService {
  static String lastSessionCookie = '';
  static Future<void>? inFlightReview;
  static final FlightWebReviewService instance = FlightWebReviewService._();
  FlightWebReviewService._();

  Future<FlightReviewRevalidation?> revalidateReview({
    required Flight flight,
    Flight? returnFlight,
    required String tui,
    required int adults,
    required int children,
    required int infants,
    required String cabinClass,
    required bool isInternational,
    String? fromCity,
    String? toCity,
    String? searchFareType,
    double? pairedGrossFare,
    double? pairedNetFare,
    double? onwardSpAmount,
    double? returnSpAmount,
    String? returnTui,
  }) async {
    final future = _revalidateReviewImpl(
      flight: flight,
      returnFlight: returnFlight,
      tui: tui,
      adults: adults,
      children: children,
      infants: infants,
      cabinClass: cabinClass,
      isInternational: isInternational,
      fromCity: fromCity,
      toCity: toCity,
      searchFareType: searchFareType,
      pairedGrossFare: pairedGrossFare,
      pairedNetFare: pairedNetFare,
      onwardSpAmount: onwardSpAmount,
      returnSpAmount: returnSpAmount,
      returnTui: returnTui,
    );
    inFlightReview = future;
    try {
      return await future;
    } finally {
      if (identical(inFlightReview, future)) {
        inFlightReview = null;
      }
    }
  }

  Future<FlightReviewRevalidation?> _revalidateReviewImpl({
    required Flight flight,
    Flight? returnFlight,
    required String tui,
    required int adults,
    required int children,
    required int infants,
    required String cabinClass,
    required bool isInternational,
    String? fromCity,
    String? toCity,
    String? searchFareType,
    double? pairedGrossFare,
    double? pairedNetFare,
    double? onwardSpAmount,
    double? returnSpAmount,
    String? returnTui,
  }) async {
    try {
      final dio = ApiClient().dio;
      final isRoundTrip = returnFlight != null;
      final payload = <String, dynamic>{
        'tripType': isRoundTrip ? 'roundtrip' : 'oneway',
        'is_roundtrip': isRoundTrip ? '1' : '0',
        'tui': tui,
        'flight_id': tui,
        'airline_name': flight.airlineName,
        'airline_logo': flight.airlineLogo,
        'flight_number': flight.flightNumber,
        'from_code': flight.fromCode,
        'to_code': flight.toCode,
        if (fromCity != null && fromCity.isNotEmpty) 'from_city': fromCity,
        if (toCity != null && toCity.isNotEmpty) 'to_city': toCity,
        'departure_time': flight.departureTime,
        'arrival_time': flight.arrivalTime,
        'departure_date': flight.departureDate,
        'arrival_date': flight.arrivalDate,
        'duration': flight.duration,
        'stops': flight.stops,
        'via': flight.via,
        'baggage': flight.baggage,
        'aircraft': flight.aircraftType,
        'price': flight.price,
        'flight_index': flight.index,
        'refundable': flight.isRefundable ? '1' : '0',
        'is_refundable': flight.isRefundable ? '1' : '0',
        'onward_fare_type': 'Retail',
        'adults': adults,
        'children': children,
        'infants': infants,
        'cabin_class': cabinClass,
        'flight_type': isInternational ? 'I' : 'D',
        'is_international': isInternational ? '1' : '0',
        if (flight.segments.isNotEmpty) 'segments': jsonEncode(flight.segments),
        if (flight.connections.isNotEmpty) 'connections': jsonEncode(flight.connections),
        if (searchFareType != null && searchFareType.isNotEmpty)
          'search_fare_type': searchFareType,
        if (pairedGrossFare != null && pairedGrossFare > 0)
          'paired_gross_fare': pairedGrossFare,
        if (pairedNetFare != null && pairedNetFare > 0)
          'paired_net_fare': pairedNetFare,
        if (onwardSpAmount != null && onwardSpAmount > 0)
          'onward_sp_amount': onwardSpAmount,
        if (returnSpAmount != null && returnSpAmount > 0)
          'return_sp_amount': returnSpAmount,
        if (returnTui != null && returnTui.isNotEmpty) 'return_tui': returnTui,
      };

      if (returnFlight != null) {
        payload.addAll({
          'return_airline_name': returnFlight.airlineName,
          'return_airline_logo': returnFlight.airlineLogo,
          'return_flight_number': returnFlight.flightNumber,
          'return_from_code': returnFlight.fromCode,
          'return_to_code': returnFlight.toCode,
          'return_departure_time': returnFlight.departureTime,
          'return_arrival_time': returnFlight.arrivalTime,
          'return_date': returnFlight.departureDate,
          'return_departure_date': returnFlight.departureDate,
          'return_arrival_date': returnFlight.arrivalDate,
          'return_duration': returnFlight.duration,
          'return_stops': returnFlight.stops,
          'return_via': returnFlight.via,
          'return_baggage': returnFlight.baggage,
          'return_aircraft': returnFlight.aircraftType,
          'return_price': returnFlight.price,
          'return_flight_index': returnFlight.index,
          'return_refundable': returnFlight.isRefundable ? '1' : '0',
          'return_fare_type': 'Retail',
          if (returnFlight.segments.isNotEmpty)
            'return_segments': jsonEncode(returnFlight.segments),
          if (returnFlight.connections.isNotEmpty)
            'return_connections': jsonEncode(returnFlight.connections),
        });
      }

      // Welcome::flight_review uses PRG (POST -> 302 redirect to GET /flight/review with session cookie)
      final postRes = await dio.post<String>(
        '${ApiEndpoints.baseUrl}/flight/review',
        data: payload,
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          responseType: ResponseType.plain,
          followRedirects: false,
          validateStatus: (s) => s != null && s < 400,
          receiveTimeout: const Duration(seconds: 90),
          sendTimeout: const Duration(seconds: 20),
        ),
      );

      String html = postRes.data ?? '';
      final statusCode = postRes.statusCode ?? 200;
      final postCookies = postRes.headers['set-cookie'] ?? const [];
      final postCookiePairs = postCookies
          .map((c) => c.split(';').first.trim())
          .where((c) => c.isNotEmpty)
          .join('; ');
      if (postCookiePairs.isNotEmpty) {
        lastSessionCookie = postCookiePairs;
      }
      debugPrint('[Review] POST status=$statusCode cookies=${postCookiePairs.isNotEmpty}');
      if (statusCode >= 300 && statusCode < 400) {
        final loc = postRes.headers.value('location');
        final targetUrl = (loc != null && loc.startsWith('http'))
            ? loc
            : '${ApiEndpoints.baseUrl}/flight/review';
        final getRes = await dio.get<String>(
          targetUrl,
          options: Options(
            responseType: ResponseType.plain,
            receiveTimeout: const Duration(seconds: 60),
            headers: postCookiePairs.isNotEmpty ? {'Cookie': postCookiePairs} : null,
          ),
        );
        final getCookies = getRes.headers['set-cookie'] ?? const [];
        final getCookiePairs = getCookies
            .map((c) => c.split(';').first.trim())
            .where((c) => c.isNotEmpty)
            .join('; ');
        if (getCookiePairs.isNotEmpty) {
          lastSessionCookie = postCookiePairs.isNotEmpty
              ? '$postCookiePairs; $getCookiePairs'
              : getCookiePairs;
        }
        debugPrint('[Review] GET status=${getRes.statusCode} cookies=${lastSessionCookie.isNotEmpty}');
        html = getRes.data ?? '';
      }

      if (!html.contains('summaryBaseFare')) {
        debugPrint('[Review] Missing summaryBaseFare, htmlLen=${html.length}');
        return null;
      }
      return parseReviewHtml(html, fallbackTui: tui);
    } catch (e) {
      debugPrint('[Review] Error: $e');
      return null;
    }
  }

  static FlightReviewRevalidation parseReviewHtml(
    String html, {
    String fallbackTui = '',
  }) {
    final tuiMatch = RegExp(
      r'''<input[^>]+name="tui"[^>]*value="([^"]*)"''',
      caseSensitive: false,
    ).firstMatch(html);
    final resolvedTui = (tuiMatch?.group(1) ?? '').trim().isNotEmpty
        ? tuiMatch!.group(1)!.trim()
        : fallbackTui;

    double? parseSpanAmount(String id) {
      final m = RegExp(
        'id="$id"[^>]*>\\s*([^<]+)',
        caseSensitive: false,
      ).firstMatch(html);
      if (m == null) return null;
      final cleaned = (m.group(1) ?? '').replaceAll(RegExp(r'[^0-9.]'), '');
      return double.tryParse(cleaned);
    }

    final baseFare = parseSpanAmount('summaryBaseFare') ?? 0;
    final taxes = parseSpanAmount('summaryTaxes') ?? 0;
    final totalAmount = parseSpanAmount('summaryTotalAmount') ?? (baseFare + taxes);
    final dispDiscount = parseSpanAmount('dispAppliedSavings') ?? 18;

    // Live fare update banner
    final fareUpdated = html.contains('Live Airline Fare Update');
    double? oldFare;
    double? newFare;
    String? fareMsg;
    if (fareUpdated) {
      final oldM = RegExp(
        r'Previous Fare:\s*<del[^>]*>\s*₹\s*([0-9,]+)',
        caseSensitive: false,
      ).firstMatch(html);
      final newM = RegExp(
        r'Updated Live Fare:\s*<strong[^>]*>\s*₹\s*([0-9,]+)',
        caseSensitive: false,
      ).firstMatch(html);
      oldFare = double.tryParse((oldM?.group(1) ?? '').replaceAll(',', ''));
      newFare = double.tryParse((newM?.group(1) ?? '').replaceAll(',', ''));
      final msgM = RegExp(
        r'Live Airline Fare Update.*?<p[^>]*>(.*?)</p>',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(html);
      if (msgM != null) {
        fareMsg = _stripTags(msgM.group(1) ?? '').trim();
      }
    }

    // Cancellation & Date Change Policy rows
    final policyRows = <FarePolicyRow>[];
    final policyBlockM = RegExp(
      r'id="cancellationPolicyTable".*?<tbody>(.*?)</tbody>',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(html);
    if (policyBlockM != null) {
      final rowMatches = RegExp(
        r'<tr[^>]*>(.*?)</tr>',
        caseSensitive: false,
        dotAll: true,
      ).allMatches(policyBlockM.group(1) ?? '');
      for (final rm in rowMatches) {
        final cells = RegExp(
          r'<td[^>]*>(.*?)</td>',
          caseSensitive: false,
          dotAll: true,
        ).allMatches(rm.group(1) ?? '').map((c) => _stripTags(c.group(1) ?? '').trim()).toList();
        if (cells.length >= 3) {
          policyRows.add(
            FarePolicyRow(
              timeframe: cells[0],
              cancellationFee: cells[1],
              dateChangeFee: cells[2],
            ),
          );
        }
      }
    }

    // Specs strip (Aircraft, Check-In Baggage, Cabin Baggage)
    String? extractSpec(String title) {
      final m = RegExp(
        '$title\\s*</div>\\s*<div[^>]*>(.*?)</div>',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(html);
      final val = _stripTags(m?.group(1) ?? '').trim();
      return val.isEmpty ? null : val;
    }

    final aircraft = extractSpec('Aircraft');
    final checkinBaggage = extractSpec('Check-In Baggage');
    final cabinBaggage = extractSpec('Cabin Baggage');

    // Parse fare tiers for onward & return sectors
    final onwardTiers = _parseSectorTiers(html, 'onward');
    final returnTiers = _parseSectorTiers(html, 'return');

    return FlightReviewRevalidation(
      tui: resolvedTui,
      baseFare: baseFare,
      taxes: taxes,
      totalAmount: totalAmount,
      displayDiscount: dispDiscount,
      fareUpdated: fareUpdated,
      oldFare: oldFare,
      newFare: newFare,
      fareChangeMsg: fareMsg,
      aircraft: aircraft,
      checkinBaggage: checkinBaggage,
      cabinBaggage: cabinBaggage,
      cancellationPolicy: policyRows,
      onwardTiers: onwardTiers,
      returnTiers: returnTiers,
    );
  }

  static List<FareTierOption> _parseSectorTiers(String html, String sector) {
    final tiers = <FareTierOption>[];
    final keys = ['Value', 'Classic', 'Flex'];
    double? baseTierPrice;

    for (final key in keys) {
      final cardMatch = RegExp(
        'id="fareTierCard_${sector}_$key".*?(?=id="fareTierCard_|id="sectorContainer_|<!-- 2\\. Maximize|\$)',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(html);
      if (cardMatch == null) continue;
      final block = cardMatch.group(0) ?? '';

      final priceM = RegExp(r'₹\s*([0-9,]+)\s*<span[^>]*>\s*per person').firstMatch(block);
      final pricePerPax = double.tryParse((priceM?.group(1) ?? '').replaceAll(',', '')) ?? 0;
      if (pricePerPax <= 0) continue;

      baseTierPrice ??= pricePerPax;

      String extractAfter(String prefix) {
        final m = RegExp('$prefix([^<]+)<', caseSensitive: false).firstMatch(block);
        return (m?.group(1) ?? '').trim();
      }

      final checkedM = RegExp(r'Checked Baggage\s*:\s*<strong[^>]*>([^<]+)', caseSensitive: false).firstMatch(block);
      final cabinM = RegExp(r'Carry-on Baggage\s*:\s*<strong[^>]*>([^<]+)', caseSensitive: false).firstMatch(block);
      final flexMatches = RegExp(r'Flexibility.*?</div>(.*?)</div>\s*<div[^>]*>\s*Seat', caseSensitive: false, dotAll: true)
          .firstMatch(block);
      final flexLines = flexMatches == null
          ? const <String>[]
          : RegExp(r'<div[^>]*>(.*?)</div>', dotAll: true)
              .allMatches(flexMatches.group(1) ?? '')
              .map((m) => _stripTags(m.group(1) ?? '').trim())
              .where((s) => s.isNotEmpty)
              .toList();

      final seatMatches = RegExp(r'Seat &amp; meal|Seat & meal', caseSensitive: false).firstMatch(block);
      String seatTxt = 'Chargeable Seats';
      String mealTxt = 'Chargeable Meals';
      if (seatMatches != null) {
        final sub = block.substring(seatMatches.end);
        final divs = RegExp(r'<div[^>]*>(.*?)</div>', dotAll: true)
            .allMatches(sub)
            .map((m) => _stripTags(m.group(1) ?? '').trim())
            .where((s) => s.isNotEmpty)
            .take(2)
            .toList();
        if (divs.isNotEmpty) seatTxt = divs[0];
        if (divs.length > 1) mealTxt = divs[1];
      }

      final badgeM = RegExp(r'border-radius:\s*20px[^>]*>(.*?)</div>', dotAll: true).firstMatch(block);
      final badge = _stripTags(badgeM?.group(1) ?? '').trim();

      tiers.add(
        FareTierOption(
          key: key,
          name: key == 'Value' ? 'Retail Fare' : (key == 'Classic' ? 'Classic' : 'Flexi Plus'),
          pricePerPax: pricePerPax,
          deltaPerPax: pricePerPax - baseTierPrice,
          checkedBaggage: (checkedM?.group(1) ?? extractAfter('Checked Baggage :')).trim(),
          cabinBaggage: (cabinM?.group(1) ?? '7 Kg').trim(),
          cancellationText: flexLines.isNotEmpty ? flexLines.first : 'As per airline policy',
          changeText: flexLines.length > 1 ? flexLines[1] : 'Standard change fee',
          seatText: seatTxt,
          mealText: mealTxt,
          badge: badge,
        ),
      );
    }
    return tiers;
  }

  static String _stripTags(String input) {
    return input
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#039;', "'")
        .replaceAll('&bull;', '•')
        .replaceAll(RegExp(r'\s+'), ' ');
  }
}
