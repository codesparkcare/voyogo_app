import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_endpoints.dart';
import 'flight_web_review_service.dart';

class AddonOption {
  final String code;
  final String name;
  final String description;
  final double amount;
  final String weight;

  const AddonOption({
    required this.code,
    required this.name,
    this.description = '',
    required this.amount,
    this.weight = '',
  });
}

class SeatCell {
  final String seatNumber;
  final String row;
  final String col;
  final double fare;
  final bool isBooked;
  final bool isEmptySpace;

  const SeatCell({
    required this.seatNumber,
    required this.row,
    required this.col,
    required this.fare,
    this.isBooked = false,
    this.isEmptySpace = false,
  });

  bool get isFree => !isBooked && !isEmptySpace && fare <= 0;
}

class AddonSector {
  final String key;
  final String tabLabel;
  final String origin;
  final String destination;
  final String airlineName;
  final String flightNumber;
  final String formattedDate;
  final List<AddonOption> meals;
  final List<AddonOption> baggage;
  final List<AddonOption> priority;
  final List<List<SeatCell>> seatRows;
  final bool hasSeats;
  final bool hasBaggage;
  final bool hasMeals;
  final bool mealsAvailable;
  final String mealsNotice;
  final bool isThroughBaggage;

  const AddonSector({
    required this.key,
    required this.tabLabel,
    required this.origin,
    required this.destination,
    this.airlineName = '',
    this.flightNumber = '',
    this.formattedDate = '',
    this.meals = const [],
    this.baggage = const [],
    this.priority = const [],
    this.seatRows = const [],
    this.hasSeats = false,
    this.hasBaggage = false,
    this.hasMeals = false,
    this.mealsAvailable = true,
    this.mealsNotice = '',
    this.isThroughBaggage = false,
  });

  bool get hasAnyAddons =>
      (hasSeats && seatRows.isNotEmpty) ||
      (hasMeals && meals.isNotEmpty) ||
      (hasBaggage && baggage.isNotEmpty) ||
      priority.isNotEmpty;
}

class FlightAddonsResponse {
  final List<AddonSector> sectors;
  final String rawNotice;
  final bool loadedFromServer;

  const FlightAddonsResponse({
    required this.sectors,
    this.rawNotice = '',
    this.loadedFromServer = false,
  });

  bool get hasAnyAddons => sectors.any((s) => s.hasAnyAddons);
}

class FlightWebAddonsService {
  /// Fetches live Benzy SSR (meals, baggage, priority, seats) from `/flight/addons`.
  /// Returns an empty [FlightAddonsResponse] if the session is unavailable or no addons exist.
  static Future<FlightAddonsResponse> fetchAddons({
    required List<Map<String, String>> passengers,
    required String contactEmail,
    required String contactMobile,
    String dialCode = '+91',
    String sessionCookie = '',
  }) async {
    try {
      final dio = Dio();
      final url = '${ApiEndpoints.baseUrl}/flight/addons';

      final formMap = <String, dynamic>{
        'contact_email': contactEmail,
        'contact_mobile': contactMobile,
        'country_code': dialCode,
      };
      for (var i = 0; i < passengers.length; i++) {
        final p = passengers[i];
        formMap['passenger_title[$i]'] = p['title'] ?? 'Mr';
        formMap['passenger_first_name[$i]'] = p['firstName'] ?? 'Guest';
        formMap['passenger_last_name[$i]'] = p['lastName'] ?? 'User';
        formMap['passenger_type[$i]'] = p['type'] ?? 'ADT';
        if ((p['dob'] ?? '').isNotEmpty) {
          formMap['passenger_dob[$i]'] = p['dob'];
        }
        if ((p['passportNo'] ?? '').isNotEmpty) {
          formMap['passenger_passport[$i]'] = p['passportNo'];
        }
      }

      if (sessionCookie.isEmpty && FlightWebReviewService.inFlightReview != null) {
        debugPrint('[Addons] Waiting for in-flight review to complete...');
        await FlightWebReviewService.inFlightReview;
      }
      final effectiveCookie = sessionCookie.isNotEmpty
          ? sessionCookie
          : FlightWebReviewService.lastSessionCookie;
      debugPrint('[Addons] POST $url cookie=${effectiveCookie.isNotEmpty}');
      final headers = <String, dynamic>{
        'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
      };
      if (effectiveCookie.isNotEmpty) {
        headers['Cookie'] = effectiveCookie;
      }

      final postRes = await dio.post<String>(
        url,
        data: FormData.fromMap(formMap),
        options: Options(
          headers: headers,
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 60),
          followRedirects: false,
          validateStatus: (s) => s != null && s < 400,
        ),
      );

      String html = postRes.data ?? '';
      debugPrint('[Addons] POST status=${postRes.statusCode} loc=${postRes.headers.value('location')}');
      if (postRes.statusCode == 302 || postRes.statusCode == 301) {
        final rawCookies = postRes.headers.map['set-cookie'] ?? const [];
        final mergedCookie = _mergeCookies(effectiveCookie, rawCookies);
        final loc = postRes.headers.value('location') ?? url;
        final getUrl = loc.startsWith('http') ? loc : '${ApiEndpoints.baseUrl}$loc';

        final getRes = await dio.get<String>(
          getUrl,
          options: Options(
            headers: {
              ...headers,
              if (mergedCookie.isNotEmpty) 'Cookie': mergedCookie,
            },
            responseType: ResponseType.plain,
            receiveTimeout: const Duration(seconds: 60),
            validateStatus: (s) => s != null && s < 400,
          ),
        );
        html = getRes.data ?? '';
      }

      if (html.isEmpty || !html.contains('addonsData')) {
        debugPrint('[Addons] Missing addonsData, htmlLen=${html.length}');
        return const FlightAddonsResponse(sectors: [], loadedFromServer: false);
      }
      final parsed = parseAddonsHtml(html);
      debugPrint('[Addons] Parsed sectors=${parsed.sectors.length} hasAny=${parsed.hasAnyAddons}');
      return parsed;
    } catch (e) {
      debugPrint('[Addons] Error: $e');
      return const FlightAddonsResponse(sectors: []);
    }
  }

  /// Parses `var addonsData = ...;` and `var sectorsList = ...;` from `flight_addons.php` HTML.
  static FlightAddonsResponse parseAddonsHtml(String html) {
    final addonsJsonStr = _extractJsJsonObject(html, 'addonsData');
    if (addonsJsonStr == null) {
      return const FlightAddonsResponse(sectors: []);
    }

    try {
      final decoded = jsonDecode(addonsJsonStr);
      if (decoded is! Map<String, dynamic>) {
        return const FlightAddonsResponse(sectors: []);
      }

      final sectors = <AddonSector>[];
      final seenKeys = <String>{};

      for (final entry in decoded.entries) {
        final key = entry.key;
        // Skip backward-compatible aliases if sector key already parsed
        if ((key == 'onward' && decoded.containsKey('onward_0')) ||
            (key == 'return' && decoded.containsKey('return_0'))) {
          continue;
        }
        if (entry.value is! Map<String, dynamic>) continue;
        final sec = entry.value as Map<String, dynamic>;
        if (!seenKeys.add(key)) continue;

        final meals = _parseAddonOptions(sec['meals']);
        final baggage = _parseAddonOptions(sec['baggage']);
        final priority = _parseAddonOptions(sec['priority']);
        final seatRows = _parseSeatRows(sec['seat_rows']);

        final hasSeats = seatRows.isNotEmpty;
        final hasBaggage = baggage.isNotEmpty;
        final hasMeals = meals.isNotEmpty;
        debugPrint(
            '[Addons] sector=$key meals=${meals.length} baggage=${baggage.length} seats=${seatRows.length} priority=${priority.length}');

        sectors.add(
          AddonSector(
            key: key,
            tabLabel: (sec['tab_label'] ??
                    '${sec['origin'] ?? ''} → ${sec['destination'] ?? ''}')
                .toString(),
            origin: (sec['origin'] ?? '').toString(),
            destination: (sec['destination'] ?? '').toString(),
            airlineName: (sec['airline_name'] ?? '').toString(),
            flightNumber: (sec['flight_number'] ?? '').toString(),
            formattedDate: (sec['formatted_date'] ?? '').toString(),
            meals: meals,
            baggage: baggage,
            priority: priority,
            seatRows: seatRows,
            hasSeats: hasSeats,
            hasBaggage: hasBaggage,
            hasMeals: hasMeals,
            mealsAvailable: sec['meals_available'] != false,
            mealsNotice: (sec['meals_notice'] ?? '').toString(),
            isThroughBaggage: sec['is_through_baggage'] == true,
          ),
        );
      }

      return FlightAddonsResponse(sectors: sectors, loadedFromServer: true);
    } catch (_) {
      return const FlightAddonsResponse(sectors: []);
    }
  }

  static List<AddonOption> _parseAddonOptions(dynamic raw) {
    final Iterable<dynamic> items =
        raw is List ? raw : (raw is Map ? raw.values : const []);
    final out = <AddonOption>[];
    for (final item in items) {
      if (item is! Map) continue;
      final code = (item['code'] ?? item['Code'] ?? '').toString();
      final name = (item['name'] ??
              item['weight'] ??
              item['Description'] ??
              item['Name'] ??
              code)
          .toString();
      final desc =
          (item['desc'] ?? item['description'] ?? item['Description'] ?? '')
              .toString();
      final amt = double.tryParse((item['price'] ??
                  item['amount'] ??
                  item['SSRNetAmount'] ??
                  item['Amount'] ??
                  '0')
              .toString()) ??
          0.0;
      final weight = (item['weight'] ?? item['Weight'] ?? '').toString();
      if (name.isEmpty && code.isEmpty) continue;
      out.add(AddonOption(
        code: code,
        name: name,
        description: desc,
        amount: amt,
        weight: weight,
      ));
    }
    return out;
  }

  static List<List<SeatCell>> _parseSeatRows(dynamic raw) {
    if (raw is! List) return const [];
    final rows = <List<SeatCell>>[];
    for (final rowItem in raw) {
      final cellsRaw = rowItem is Map ? rowItem['seats'] : rowItem;
      if (cellsRaw is! List) continue;
      final cells = <SeatCell>[];
      for (final c in cellsRaw) {
        if (c is! Map) continue;
        final seatNo = (c['seat_number'] ?? c['SeatNumber'] ?? '').toString();
        final fare = double.tryParse(
                (c['fare'] ?? c['Fare'] ?? c['Amount'] ?? '0').toString()) ??
            0.0;
        final booked = c['is_booked'] == true ||
            c['SeatStatus'] == 'Booked' ||
            c['SeatStatus'] == 'Blocked';
        final empty = seatNo.isEmpty || c['is_empty'] == true;
        cells.add(SeatCell(
          seatNumber: seatNo,
          row: (c['row'] ?? '').toString(),
          col: (c['col'] ?? '').toString(),
          fare: fare,
          isBooked: booked,
          isEmptySpace: empty,
        ));
      }
      if (cells.isNotEmpty) rows.add(cells);
    }
    return rows;
  }

  static String? _extractJsJsonObject(String html, String varName) {
    final marker = 'var $varName =';
    final idx = html.indexOf(marker);
    if (idx == -1) return null;
    final start = html.indexOf('{', idx + marker.length);
    if (start == -1) return null;

    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var i = start; i < html.length; i++) {
      final ch = html.codeUnitAt(i);
      if (escaped) {
        escaped = false;
        continue;
      }
      if (ch == 92 /* \ */) {
        escaped = true;
        continue;
      }
      if (ch == 34 /* " */) {
        inString = !inString;
        continue;
      }
      if (!inString) {
        if (ch == 123 /* { */) depth++;
        if (ch == 125 /* } */) {
          depth--;
          if (depth == 0) {
            return html.substring(start, i + 1);
          }
        }
      }
    }
    return null;
  }

  static String _mergeCookies(String existing, List<String> setCookies) {
    final pairs = <String>[];
    if (existing.isNotEmpty) pairs.add(existing);
    for (final c in setCookies) {
      final part = c.split(';').first.trim();
      if (part.isNotEmpty) pairs.add(part);
    }
    return pairs.join('; ');
  }
}
