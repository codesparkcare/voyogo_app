import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/airport.dart';

enum AirportScope { all, domestic, international }

class _IndexedAirport {
  final Airport airport;
  final String codeLower;
  final String cityLower;
  final String aliasLower;
  final String airportLower;
  final String countryLower;
  final String haystack;

  _IndexedAirport(this.airport)
      : codeLower = airport.code.toLowerCase(),
        cityLower = airport.city.toLowerCase(),
        aliasLower = airport.alias.toLowerCase(),
        airportLower = airport.airport.toLowerCase(),
        countryLower = airport.country.toLowerCase(),
        haystack = '${airport.code} ${airport.city} ${airport.alias} ${airport.airport} ${airport.country}'.toLowerCase();
}

class AirportCatalogService {
  static final AirportCatalogService instance = AirportCatalogService._();
  AirportCatalogService._();

  static const Map<String, String> _knownHubCities = {
    'AMD': 'Ahmedabad',
    'ATQ': 'Amritsar',
    'BLR': 'Bangalore',
    'BHO': 'Bhopal',
    'BBI': 'Bhubaneswar',
    'BOM': 'Mumbai',
    'CCU': 'Kolkata',
    'COK': 'Kochi',
    'DEL': 'Delhi',
    'DMM': 'Dammam',
    'GOI': 'Goa',
    'GOX': 'Goa (Mopa)',
    'HYD': 'Hyderabad',
    'IDR': 'Indore',
    'JAI': 'Jaipur',
    'LKO': 'Lucknow',
    'MAA': 'Chennai',
    'NAG': 'Nagpur',
    'PAT': 'Patna',
    'PNQ': 'Pune',
    'SXR': 'Srinagar',
    'TRV': 'Thiruvananthapuram',
    'CCJ': 'Kozhikode',
    'CNN': 'Kannur',
    'IXE': 'Mangaluru',
    'AUH': 'Abu Dhabi',
    'BAH': 'Bahrain',
    'BKK': 'Bangkok',
    'CMB': 'Colombo',
    'DOH': 'Doha',
    'DXB': 'Dubai',
    'IST': 'Istanbul',
    'JED': 'Jeddah',
    'KUL': 'Kuala Lumpur',
    'KWI': 'Kuwait',
    'LHR': 'London',
    'MCT': 'Muscat',
    'RUH': 'Riyadh',
    'SHJ': 'Sharjah',
    'SIN': 'Singapore',
  };

  List<_IndexedAirport>? _indexed;
  Map<String, String>? _codeToCity;
  Future<void>? _loadFuture;

  Future<void> ensureLoaded() {
    if (_indexed != null) return Future.value();
    return _loadFuture ??= _loadFromBundle();
  }

  Future<void> _loadFromBundle() async {
    final raw = await rootBundle.loadString('assets/data/airports.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    final cityMap = <String, String>{};
    _indexed = decoded.map((e) {
      final ap = Airport.fromJson(Map<String, dynamic>.from(e as Map));
      if (ap.code.isNotEmpty && ap.city.isNotEmpty) {
        cityMap.putIfAbsent(ap.code.toUpperCase(), () => ap.city);
      }
      return _IndexedAirport(ap);
    }).toList(growable: false);
    _codeToCity = cityMap;
  }

  String cityNameForCode(String code) {
    final upper = code.trim().toUpperCase();
    if (upper.isEmpty) return '';
    return _codeToCity?[upper] ?? _knownHubCities[upper] ?? upper;
  }

  bool _matchesScope(Airport a, AirportScope scope) {
    switch (scope) {
      case AirportScope.all:
        return true;
      case AirportScope.domestic:
        return a.isDomestic;
      case AirportScope.international:
        return !a.isDomestic;
    }
  }

  Future<List<Airport>> getPopular({AirportScope scope = AirportScope.all}) async {
    await ensureLoaded();
    return _indexed!
        .where((item) => item.airport.popular && _matchesScope(item.airport, scope))
        .map((item) => item.airport)
        .toList(growable: false);
  }

  Future<List<Airport>> search(
    String query, {
    AirportScope scope = AirportScope.all,
    int limit = 150,
  }) async {
    await ensureLoaded();
    final items = _indexed!;
    final cleanQ = query
        .toLowerCase()
        .replaceAll(RegExp(r'[(),]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (cleanQ.isEmpty) {
      return items
          .where((item) => _matchesScope(item.airport, scope))
          .take(limit)
          .map((item) => item.airport)
          .toList(growable: false);
    }

    final words = cleanQ.split(' ').where((w) => w.isNotEmpty).toList(growable: false);
    final scored = <({Airport airport, int score})>[];

    for (final item in items) {
      if (!_matchesScope(item.airport, scope)) continue;

      bool allMatch = true;
      for (final word in words) {
        if (!item.haystack.contains(word)) {
          allMatch = false;
          break;
        }
      }
      if (!allMatch) continue;

      scored.add((airport: item.airport, score: _scoreMatch(item, cleanQ)));
    }

    scored.sort((a, b) {
      final scoreCmp = a.score.compareTo(b.score);
      if (scoreCmp != 0) return scoreCmp;
      if (a.airport.popular != b.airport.popular) {
        return a.airport.popular ? -1 : 1;
      }
      if (a.airport.type != b.airport.type) {
        return a.airport.type == 'P' ? -1 : 1;
      }
      if (a.airport.isDomestic != b.airport.isDomestic) {
        return a.airport.isDomestic ? -1 : 1;
      }
      return a.airport.city.compareTo(b.airport.city);
    });

    return scored.take(limit).map((e) => e.airport).toList(growable: false);
  }

  int _scoreMatch(_IndexedAirport item, String q) {
    if (item.codeLower == q) return 0;
    if (item.codeLower.startsWith(q)) return 1;
    if (item.cityLower == q || item.aliasLower == q) return 2;
    if (item.cityLower.startsWith(q) || item.aliasLower.startsWith(q)) return 3;
    if (item.airportLower.startsWith(q)) return 4;
    if (item.cityLower.contains(q) || item.aliasLower.contains(q)) return 5;
    if (item.airportLower.contains(q)) return 6;
    return 7;
  }
}
