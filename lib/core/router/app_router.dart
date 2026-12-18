import 'package:go_router/go_router.dart';
import '../../core/widgets/voyogo_web_screen.dart';
import '../../features/auth/presentation/otp_login_screen.dart';
import '../../features/auth/presentation/profile_screen.dart';
import '../../features/flight/models/airport.dart';
import '../../features/flight/models/flight.dart';
import '../../features/flight/models/flight_booking.dart';
import '../../features/flight/models/passenger.dart';
import '../../features/flight/presentation/flight_results_screen.dart';
import '../../features/flight/presentation/flight_review_screen.dart';
import '../../features/flight/presentation/flight_search_screen.dart';
import '../../features/flight/presentation/flight_ssr_screen.dart';
import '../../features/flight/presentation/flight_ticket_screen.dart';
import '../../features/flight/presentation/passenger_details_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/hotel/models/hotel.dart';
import '../../features/hotel/models/hotel_booking.dart';
import '../../features/hotel/models/room.dart';
import '../../features/hotel/presentation/hotel_detail_screen.dart';
import '../../features/hotel/presentation/hotel_guest_screen.dart';
import '../../features/hotel/presentation/hotel_results_screen.dart';
import '../../features/hotel/presentation/hotel_review_screen.dart';
import '../../features/hotel/presentation/hotel_search_screen.dart';
import '../../features/hotel/presentation/hotel_voucher_screen.dart';
import '../../features/trips/presentation/my_trips_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/trips',
      builder: (context, state) => const MyTripsScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const OtpLoginScreen(),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/web',
      builder: (context, state) {
        final extra = (state.extra as Map<String, dynamic>?) ?? const {};
        return VoyogoWebScreen(
          title: (extra['title'] ?? 'Voyogo').toString(),
          url: (extra['url'] ?? 'https://voyogos.com/').toString(),
          activeKey: (extra['activeKey'] ?? '').toString(),
          openLogin: extra['openLogin'] == true,
        );
      },
    ),

    // FLIGHT ROUTES
    GoRoute(
      path: '/flights/search',
      builder: (context, state) => const FlightSearchScreen(),
    ),
    GoRoute(
      path: '/flights/results',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return FlightResultsScreen(
          from: extra['from'] as Airport,
          to: extra['to'] as Airport,
          deptDate: extra['deptDate'] as DateTime,
          returnDate: extra['returnDate'] as DateTime?,
          tripType: extra['tripType'] as String,
          adults: extra['adults'] as int,
          children: extra['children'] as int,
          infants: extra['infants'] as int,
          cabinClass: extra['cabinClass'] as String,
        );
      },
    ),
    GoRoute(
      path: '/flights/passengers',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
          return PassengerDetailsScreen(
          flight: extra['flight'] as Flight,
          returnFlight: extra['returnFlight'] as Flight?,
          tui: extra['tui'] as String,
          adults: extra['adults'] as int,
          children: extra['children'] as int,
          infants: extra['infants'] as int,
          deptDate: extra['deptDate'] as DateTime,
          cabinClass: extra['cabinClass'] as String,
          returnDate: extra['returnDate'] as DateTime?,
          fromCity: extra['fromCity'] as String?,
          toCity: extra['toCity'] as String?,
          searchFareType: extra['searchFareType'] as String?,
          pairedGrossFare: (extra['pairedGrossFare'] as num?)?.toDouble(),
          pairedNetFare: (extra['pairedNetFare'] as num?)?.toDouble(),
          onwardSpAmount: (extra['onwardSpAmount'] as num?)?.toDouble(),
          returnSpAmount: (extra['returnSpAmount'] as num?)?.toDouble(),
          returnTui: extra['returnTui'] as String?,
          isInternational: extra['isInternational'] as bool?,
        );
      },
    ),
    GoRoute(
      path: '/flights/ssr',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return FlightSsrScreen(
          flight: extra['flight'] as Flight,
          returnFlight: extra['returnFlight'] as Flight?,
          tui: extra['tui'] as String,
          passengers: extra['passengers'] as List<Passenger>,
          contact: extra['contact'] as Map<String, String>,
          deptDate: extra['deptDate'] as DateTime,
          reviewAdjustment: (extra['reviewAdjustment'] as num?)?.toDouble() ?? 0.0,
        );
      },
    ),
    GoRoute(
      path: '/flights/review',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return FlightReviewScreen(
          flight: extra['flight'] as Flight,
          returnFlight: extra['returnFlight'] as Flight?,
          tui: extra['tui'] as String,
          passengers: extra['passengers'] as List<Passenger>,
          contact: extra['contact'] as Map<String, String>,
          deptDate: extra['deptDate'] as DateTime,
          selectedSeats: extra['selectedSeats'] as List<String>,
          selectedMeal: extra['selectedMeal'] as String?,
          selectedBaggage: extra['selectedBaggage'] as String?,
          addonsTotal: extra['addonsTotal'] as double,
        );
      },
    ),
    GoRoute(
      path: '/flights/ticket',
      builder: (context, state) {
        final booking = state.extra as FlightBooking;
        return FlightTicketScreen(booking: booking);
      },
    ),

    // HOTEL ROUTES
    GoRoute(
      path: '/hotels/search',
      builder: (context, state) => const HotelSearchScreen(),
    ),
    GoRoute(
      path: '/hotels/results',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return HotelResultsScreen(
          city: extra['city'] as String,
          checkin: extra['checkin'] as DateTime,
          checkout: extra['checkout'] as DateTime,
          rooms: extra['rooms'] as int,
          adults: extra['adults'] as int,
          children: extra['children'] as int,
        );
      },
    ),
    GoRoute(
      path: '/hotels/detail',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return HotelDetailScreen(
          hotel: extra['hotel'] as Hotel,
          checkin: extra['checkin'] as DateTime,
          checkout: extra['checkout'] as DateTime,
          rooms: extra['rooms'] as int,
          adults: extra['adults'] as int,
          children: extra['children'] as int,
          searchId: extra['searchId'] as String?,
          searchTracingKey: extra['searchTracingKey'] as String?,
          city: extra['city'] as String?,
        );
      },
    ),
    GoRoute(
      path: '/hotels/guest',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return HotelGuestScreen(
          hotel: extra['hotel'] as Hotel,
          room: extra['room'] as HotelRoom,
          checkin: extra['checkin'] as DateTime,
          checkout: extra['checkout'] as DateTime,
          rooms: extra['rooms'] as int,
          adults: extra['adults'] as int,
          children: extra['children'] as int,
        );
      },
    ),
    GoRoute(
      path: '/hotels/review',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return HotelReviewScreen(
          hotel: extra['hotel'] as Hotel,
          room: extra['room'] as HotelRoom,
          checkin: extra['checkin'] as DateTime,
          checkout: extra['checkout'] as DateTime,
          rooms: extra['rooms'] as int,
          adults: extra['adults'] as int,
          children: extra['children'] as int,
          leadGuest: (extra['leadGuest'] as Map<String, String>?) ?? const {},
        );
      },
    ),
    GoRoute(
      path: '/hotels/voucher',
      builder: (context, state) {
        final booking = state.extra as HotelBooking;
        return HotelVoucherScreen(booking: booking);
      },
    ),
  ],
);
