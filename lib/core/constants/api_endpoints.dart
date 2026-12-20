class ApiEndpoints {
  // Default points to live server; can toggle to local during testing
  static const String liveBaseUrl = 'https://voyogos.com';
  static const String localBaseUrl = 'http://10.0.2.2/voyogo'; // Android emulator localhost alias
  
  static String baseUrl = liveBaseUrl;

  // Airports
  static String get airports => '$baseUrl/api/airports';

  // Flights
  static String get flightSearch => '$baseUrl/api/flight/search';
  static String get flightFareRule => '$baseUrl/api/flight/fare_rule';
  static String get flightSsr => '$baseUrl/api/flight/ssr';
  static String get flightReprice => '$baseUrl/api/flight/reprice';
  static String get flightBook => '$baseUrl/api/flight/book';
  static String flightTicket(String ref) => '$baseUrl/api/flight/ticket/$ref';

  // Hotels
  static String get hotelAutosuggest => '$baseUrl/api/hotel/autosuggest';
  static String get hotelSearch => '$baseUrl/api/hotel/search';
  static String hotelDetail(String id) => '$baseUrl/api/hotel/detail/$id';
  static String get hotelReprice => '$baseUrl/api/hotel/reprice';
  static String get hotelBook => '$baseUrl/api/hotel/book';
  static String hotelVoucher(String ref) => '$baseUrl/api/hotel/voucher/$ref';

  // Payment
  static String get createOrder => '$baseUrl/api/create-order';
  static String get verifyPayment => '$baseUrl/api/verify-payment';

  // User Bookings
  static String get myBookings => '$baseUrl/api/user/bookings';

  // App Settings
  static String get appSettings => '$baseUrl/api/app-settings';
}
