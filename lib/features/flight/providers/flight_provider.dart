import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/airport.dart';
import '../models/flight.dart';
import '../models/flight_booking.dart';
import '../models/paired_itinerary.dart';
import '../models/passenger.dart';
import '../services/airport_catalog_service.dart';
import '../services/flight_web_search_service.dart';

// State classes
class FlightSearchState {
  final bool isLoading;
  final String? error;
  final String? tui;
  final bool isInternational;
  final List<Flight> flights;
  final List<Flight> returnFlights;
  final List<PairedItinerary> pairedItineraries;
  final Map<String, String> airlines;

  FlightSearchState({
    this.isLoading = false,
    this.error,
    this.tui,
    this.isInternational = false,
    this.flights = const [],
    this.returnFlights = const [],
    this.pairedItineraries = const [],
    this.airlines = const {},
  });

  FlightSearchState copyWith({
    bool? isLoading,
    String? error,
    String? tui,
    bool? isInternational,
    List<Flight>? flights,
    List<Flight>? returnFlights,
    List<PairedItinerary>? pairedItineraries,
    Map<String, String>? airlines,
  }) {
    return FlightSearchState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      tui: tui ?? this.tui,
      isInternational: isInternational ?? this.isInternational,
      flights: flights ?? this.flights,
      returnFlights: returnFlights ?? this.returnFlights,
      pairedItineraries: pairedItineraries ?? this.pairedItineraries,
      airlines: airlines ?? this.airlines,
    );
  }
}

class FlightNotifier extends StateNotifier<FlightSearchState> {
  FlightNotifier() : super(FlightSearchState());

  final _client = ApiClient();

  Future<void> searchFlights({
    required String tripType,
    required String from,
    required String to,
    String? fromLabel,
    String? toLabel,
    required String departureDate,
    String? returnDate,
    int adults = 1,
    int children = 0,
    int infants = 0,
    String cabinClass = 'Economy',
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final result = await FlightWebSearchService.instance.searchFlights(
        tripType: tripType,
        fromCode: from,
        toCode: to,
        fromLabel: fromLabel,
        toLabel: toLabel,
        departureDate: departureDate,
        returnDate: returnDate,
        adults: adults,
        children: children,
        infants: infants,
        cabinClass: cabinClass,
      );

      state = state.copyWith(
        isLoading: false,
        tui: result.tui,
        isInternational: result.isInternational,
        flights: result.flights,
        returnFlights: result.returnFlights,
        pairedItineraries: result.pairedItineraries,
        airlines: result.airlines,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Unable to fetch live flight results: $e',
      );
    }
  }

  Future<FlightBooking?> bookFlight({
    required String tui,
    required Flight flight,
    required List<Passenger> passengers,
    required Map<String, String> contact,
    required double amount,
    required String paymentId,
    required String orderId,
    List<dynamic> ssrAddons = const [],
  }) async {
    try {
      final res = await _client.dio.post(
        ApiEndpoints.flightBook,
        data: {
          'tui': tui,
          'booking_type': 'HP',
          'passengers': passengers.map((p) => p.toJson()).toList(),
          'contact': contact,
          'amount': amount,
          'payment_id': paymentId,
          'order_id': orderId,
          'flight_details': flight.toJson(),
          'ssr_addons': ssrAddons,
        },
      );

      if (res.statusCode == 200 && res.data['success'] == true) {
        return FlightBooking.fromJson(Map<String, dynamic>.from(res.data['data']));
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}

final flightProvider = StateNotifierProvider<FlightNotifier, FlightSearchState>((ref) {
  return FlightNotifier();
});

// Airport autosuggest provider backed by full Benzy domestic & international catalog
final airportSearchProvider = FutureProvider.family<List<Airport>, String>((ref, query) async {
  return AirportCatalogService.instance.search(query);
});

class AirportQuery {
  final String query;
  final AirportScope scope;

  const AirportQuery(this.query, this.scope);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AirportQuery && other.query == query && other.scope == scope;

  @override
  int get hashCode => Object.hash(query, scope);
}

final scopedAirportSearchProvider =
    FutureProvider.family<List<Airport>, AirportQuery>((ref, params) async {
  return AirportCatalogService.instance.search(params.query, scope: params.scope);
});

final popularAirportsProvider =
    FutureProvider.family<List<Airport>, AirportScope>((ref, scope) async {
  return AirportCatalogService.instance.getPopular(scope: scope);
});
