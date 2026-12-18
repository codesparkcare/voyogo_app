import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/hotel.dart';
import '../models/hotel_booking.dart';
import '../models/room.dart';

class HotelSearchState {
  final bool isLoading;
  final String? error;
  final String? searchId;
  final String? searchTracingKey;
  final List<Hotel> hotels;

  HotelSearchState({
    this.isLoading = false,
    this.error,
    this.searchId,
    this.searchTracingKey,
    this.hotels = const [],
  });

  HotelSearchState copyWith({
    bool? isLoading,
    String? error,
    String? searchId,
    String? searchTracingKey,
    List<Hotel>? hotels,
  }) {
    return HotelSearchState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      searchId: searchId ?? this.searchId,
      searchTracingKey: searchTracingKey ?? this.searchTracingKey,
      hotels: hotels ?? this.hotels,
    );
  }
}

class HotelNotifier extends StateNotifier<HotelSearchState> {
  HotelNotifier() : super(HotelSearchState());

  final _client = ApiClient();

  Future<void> searchHotels({
    required String city,
    required String checkin,
    required String checkout,
    int rooms = 1,
    int adults = 2,
    int children = 0,
    String? locationId,
    Map<String, dynamic>? geoCode,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    final cleanCity = city.split(',').first.trim();

    try {
      final res = await _client.dio.post(
        ApiEndpoints.hotelSearch,
        data: {
          'city': cleanCity,
          'checkin': checkin,
          'checkout': checkout,
          'rooms': rooms,
          'adults': adults,
          'children': children,
          'location_id': locationId,
          'geo_code': geoCode,
        },
      );

      if (res.statusCode == 200 && res.data['success'] == true) {
        final data = res.data['data'] ?? {};
        final rawHotels = (data['hotels'] as List?) ?? [];
        final hotels = rawHotels.map((h) => Hotel.fromJson(Map<String, dynamic>.from(h))).toList();

        state = state.copyWith(
          isLoading: false,
          searchId: data['search_id']?.toString(),
          searchTracingKey: data['search_tracing_key']?.toString(),
          hotels: hotels,
          error: null,
        );
      } else {
        final msg = res.data?['message'] ?? 'Failed to load hotels (${res.statusCode})';
        state = state.copyWith(
          isLoading: false,
          hotels: [],
          error: msg.toString(),
        );
      }
    } catch (e, st) {
      if (kDebugMode) {
        print('[HotelNotifier Error] $e\n$st');
      }
      state = state.copyWith(
        isLoading: false,
        hotels: [],
        error: 'Unable to fetch hotels from live server. Please check your internet connection.',
      );
    }
  }

  Future<Map<String, dynamic>?> fetchHotelDetails({
    required String hotelId,
    String? searchId,
    String? searchTracingKey,
    required String city,
    required String checkin,
    required String checkout,
  }) async {
    try {
      final res = await _client.dio.get(
        '${ApiEndpoints.baseUrl}/api/hotel/detail/$hotelId',
        queryParameters: {
          if (searchId != null && searchId.isNotEmpty) 'search_id': searchId,
          if (searchTracingKey != null && searchTracingKey.isNotEmpty) 'search_tracing_key': searchTracingKey,
          'city': city,
          'checkin': checkin,
          'checkout': checkout,
        },
      );
      if (res.statusCode == 200 && res.data['success'] == true) {
        final data = res.data['data'] ?? {};
        return Map<String, dynamic>.from(data['hotel_details'] ?? {});
      }
    } catch (e, st) {
      if (kDebugMode) {
        print('[fetchHotelDetails Error] $e\n$st');
      }
    }
    return null;
  }

  Future<HotelBooking?> bookHotel({
    required Hotel hotel,
    required HotelRoom room,
    required String checkin,
    required String checkout,
    required int rooms,
    required int adults,
    required int children,
    required double totalAmount,
    required Map<String, String> leadGuest,
    required String paymentId,
    required String orderId,
  }) async {
    try {
      final res = await _client.dio.post(
        ApiEndpoints.hotelBook,
        data: {
          'hotel_id': hotel.hotelId,
          'hotel_name': hotel.name,
          'hotel_address': hotel.address,
          'hotel_image': hotel.thumbnailImage,
          'room_type': room.roomType,
          'room_id': room.roomId,
          'board_type': room.boardType,
          'city': hotel.address.split(',').first,
          'checkin': checkin,
          'checkout': checkout,
          'rooms': rooms,
          'adults': adults,
          'children': children,
          'total_amount': totalAmount,
          'lead_guest': leadGuest,
          'payment_id': paymentId,
          'order_id': orderId,
          'provider': hotel.provider,
        },
      );

      if (res.statusCode == 200 && res.data['success'] == true) {
        return HotelBooking.fromJson(Map<String, dynamic>.from(res.data['data']));
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}

final hotelProvider = StateNotifierProvider<HotelNotifier, HotelSearchState>((ref) {
  return HotelNotifier();
});

// Hotel destination autosuggest provider
final hotelAutosuggestProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, query) async {
  final client = ApiClient();
  try {
    final res = await client.dio.get(
      ApiEndpoints.hotelAutosuggest,
      queryParameters: {'q': query},
    );
    if (res.statusCode == 200 && res.data['success'] == true) {
      final list = (res.data['data'] as List?) ?? [];
      return list.map((e) => Map<String, dynamic>.from(e)).toList();
    }
  } catch (_) {}
  return [];
});
