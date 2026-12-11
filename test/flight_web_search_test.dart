import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voyogo_app/features/flight/models/airport.dart';
import 'package:voyogo_app/features/flight/models/flight.dart';
import 'package:voyogo_app/features/flight/models/passenger.dart';
import 'package:voyogo_app/features/flight/presentation/flight_filter_drawer.dart';
import 'package:voyogo_app/features/flight/presentation/flight_results_screen.dart';
import 'package:voyogo_app/features/flight/presentation/flight_review_screen.dart';
import 'package:voyogo_app/features/flight/presentation/passenger_details_screen.dart';
import 'package:voyogo_app/features/flight/providers/flight_provider.dart';
import 'package:voyogo_app/features/flight/services/flight_web_review_service.dart';
import 'package:voyogo_app/features/flight/services/flight_web_search_service.dart';

class _FakeFlightNotifier extends FlightNotifier {
  final FlightSearchState presetState;
  String? lastFromLabel;
  String? lastToLabel;
  String? lastTripType;

  _FakeFlightNotifier(this.presetState);

  @override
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
    lastTripType = tripType;
    lastFromLabel = fromLabel;
    lastToLabel = toLabel;
    state = presetState;
  }
}

const _samplePairedHtml = '''
<html><body>
<script>
const rtSearchQuery = {"from_code":"DMM","to_code":"MAA","fare_type":"RS","tui":"RS-TUI-123","adults":3,"children":0,"infants":0};
const pairedIntlData = [
  {
    "card_id": "G9_RS_1",
    "search_fare_type": "RS",
    "is_multi_airline": false,
    "airline_code": "G9",
    "airline_name": "Air Arabia",
    "airline_logo": "",
    "return_airline_code": "G9",
    "return_airline_name": "Air Arabia",
    "return_airline_logo": "",
    "pair_gross": 163580.0,
    "pair_net": 158000.0,
    "refundable": false,
    "notice": "",
    "tui": "RS-TUI-123",
    "return_tui": "RS-TUI-123",
    "max_stops": 1,
    "all_vias": ["SHJ"],
    "total_duration_mins": 1640,
    "onward_options": [
      {
        "opt_key": "o1",
        "flight_number": "G9-161",
        "airline_code": "G9",
        "airline_name": "Air Arabia",
        "airline_logo": "",
        "from_code": "DMM",
        "to_code": "MAA",
        "departure_time": "04:45",
        "arrival_time": "03:00",
        "departure_date": "2026-12-24",
        "arrival_date": "2026-12-25",
        "duration": "19h 45m",
        "stops": 1,
        "via": "SHJ",
        "baggage": "20 Kg",
        "aircraft": "A320",
        "flight_index": "ON-IDX-1",
        "tui": "RS-TUI-123"
      },
      {
        "opt_key": "o2",
        "flight_number": "G9-164",
        "airline_code": "G9",
        "airline_name": "Air Arabia",
        "airline_logo": "",
        "from_code": "DMM",
        "to_code": "MAA",
        "departure_time": "09:25",
        "arrival_time": "03:00",
        "departure_date": "2026-12-24",
        "arrival_date": "2026-12-25",
        "duration": "15h 05m",
        "stops": 1,
        "via": "SHJ",
        "baggage": "20 Kg",
        "aircraft": "A320",
        "flight_index": "ON-IDX-2",
        "tui": "RS-TUI-123"
      }
    ],
    "return_options": [
      {
        "opt_key": "r1",
        "flight_number": "G9-472",
        "airline_code": "G9",
        "airline_name": "Air Arabia",
        "airline_logo": "",
        "from_code": "MAA",
        "to_code": "DMM",
        "departure_time": "03:40",
        "arrival_time": "08:45",
        "departure_date": "2027-01-24",
        "arrival_date": "2027-01-24",
        "duration": "7h 35m",
        "stops": 1,
        "via": "SHJ",
        "baggage": "20 Kg",
        "aircraft": "A320",
        "flight_index": "RET-IDX-1",
        "tui": "RS-TUI-123"
      }
    ],
    "valid_pairs": {
      "o1||r1": {
        "pair_gross": 163580.0,
        "pair_net": 158000.0,
        "alloc_onward_gross": 81790.0,
        "alloc_return_gross": 81790.0,
        "sp_onward_amount": 79000.0,
        "sp_return_amount": 79000.0,
        "onward_index": "ON-IDX-1",
        "return_index": "RET-IDX-1",
        "tui": "RS-TUI-123",
        "return_tui": "RS-TUI-123"
      },
      "o2||r1": {
        "pair_gross": 164901.0,
        "pair_net": 159000.0,
        "alloc_onward_gross": 82450.5,
        "alloc_return_gross": 82450.5,
        "sp_onward_amount": 79500.0,
        "sp_return_amount": 79500.0,
        "onward_index": "ON-IDX-2",
        "return_index": "RET-IDX-1",
        "tui": "RS-TUI-123",
        "return_tui": "RS-TUI-123"
      }
    }
  },
  {
    "card_id": "WY_RS_2",
    "search_fare_type": "RS",
    "is_multi_airline": false,
    "airline_code": "WY",
    "airline_name": "Oman Air",
    "airline_logo": "",
    "return_airline_code": "WY",
    "return_airline_name": "Oman Air",
    "return_airline_logo": "",
    "pair_gross": 170784.0,
    "pair_net": 165000.0,
    "refundable": true,
    "notice": "",
    "tui": "RS-TUI-123",
    "return_tui": "RS-TUI-123",
    "max_stops": 1,
    "all_vias": ["MCT"],
    "total_duration_mins": 1100,
    "onward_options": [
      {
        "opt_key": "wo1",
        "flight_number": "WY-694",
        "airline_code": "WY",
        "airline_name": "Oman Air",
        "airline_logo": "",
        "from_code": "DMM",
        "to_code": "MAA",
        "departure_time": "17:40",
        "arrival_time": "06:20",
        "departure_date": "2026-12-24",
        "arrival_date": "2026-12-25",
        "duration": "10h 10m",
        "stops": 1,
        "via": "MCT",
        "baggage": "30 Kg",
        "aircraft": "B737",
        "flight_index": "WY-ON-1",
        "tui": "RS-TUI-123"
      }
    ],
    "return_options": [
      {
        "opt_key": "wr1",
        "flight_number": "WY-254",
        "airline_code": "WY",
        "airline_name": "Oman Air",
        "airline_logo": "",
        "from_code": "MAA",
        "to_code": "DMM",
        "departure_time": "15:00",
        "arrival_time": "20:50",
        "departure_date": "2027-01-24",
        "arrival_date": "2027-01-24",
        "duration": "8h 20m",
        "stops": 1,
        "via": "MCT",
        "baggage": "30 Kg",
        "aircraft": "B737",
        "flight_index": "WY-RET-1",
        "tui": "RS-TUI-123"
      }
    ],
    "valid_pairs": {
      "wo1||wr1": {
        "pair_gross": 170784.0,
        "pair_net": 165000.0,
        "alloc_onward_gross": 85392.0,
        "alloc_return_gross": 85392.0,
        "sp_onward_amount": 82500.0,
        "sp_return_amount": 82500.0,
        "onward_index": "WY-ON-1",
        "return_index": "WY-RET-1",
        "tui": "RS-TUI-123",
        "return_tui": "RS-TUI-123"
      }
    }
  }
];
const onwardData = [
  {
    "ResultID": "ON-RES-1",
    "AirlineCode": "G9",
    "AirlineName": "Air Arabia",
    "AirlineLogo": "",
    "FlightNumber": "G9-161",
    "FromCode": "DMM",
    "ToCode": "MAA",
    "DepartureTime": "04:45",
    "ArrivalTime": "03:00",
    "DepartureDate": "2026-12-24",
    "ArrivalDate": "2026-12-25",
    "Duration": "19h 45m",
    "Stops": 1,
    "via": "SHJ",
    "Price": 81790.0,
    "Baggage": "20 Kg",
    "Refundable": false,
    "SeatsLeft": 6,
    "FlightIndex": "ON-IDX-1"
  },
  {
    "ResultID": "ON-RES-2",
    "AirlineCode": "WY",
    "AirlineName": "Oman Air",
    "AirlineLogo": "",
    "FlightNumber": "WY-694",
    "FromCode": "DMM",
    "ToCode": "MAA",
    "DepartureTime": "17:40",
    "ArrivalTime": "06:20",
    "DepartureDate": "2026-12-24",
    "ArrivalDate": "2026-12-25",
    "Duration": "10h 10m",
    "Stops": 1,
    "via": "MCT",
    "Price": 85392.0,
    "Baggage": "30 Kg",
    "Refundable": true,
    "SeatsLeft": 4,
    "FlightIndex": "WY-ON-1"
  }
];
const returnData = [
  {
    "ResultID": "RET-RES-1",
    "AirlineCode": "G9",
    "AirlineName": "Air Arabia",
    "AirlineLogo": "",
    "FlightNumber": "G9-472",
    "FromCode": "MAA",
    "ToCode": "DMM",
    "DepartureTime": "03:40",
    "ArrivalTime": "08:45",
    "DepartureDate": "2027-01-24",
    "ArrivalDate": "2027-01-24",
    "Duration": "7h 35m",
    "Stops": 1,
    "via": "SHJ",
    "Price": 81790.0,
    "Baggage": "20 Kg",
    "Refundable": false,
    "SeatsLeft": 7,
    "FlightIndex": "RET-IDX-1"
  },
  {
    "ResultID": "RET-RES-2",
    "AirlineCode": "WY",
    "AirlineName": "Oman Air",
    "AirlineLogo": "",
    "FlightNumber": "WY-254",
    "FromCode": "MAA",
    "ToCode": "DMM",
    "DepartureTime": "15:00",
    "ArrivalTime": "20:50",
    "DepartureDate": "2027-01-24",
    "ArrivalDate": "2027-01-24",
    "Duration": "8h 20m",
    "Stops": 1,
    "via": "MCT",
    "Price": 85392.0,
    "Baggage": "30 Kg",
    "Refundable": true,
    "SeatsLeft": 3,
    "FlightIndex": "WY-RET-1"
  }
];
</script>
</body></html>
''';

const _sampleOneWayHtml = '''
<html><body>
<div class="f-card" id="flight_card_0">
  <span>4 Left</span>
  <form action="https://voyogos.com/flight/review" method="POST">
    <input type="hidden" name="airline_name" value="IndiGo">
    <input type="hidden" name="airline_logo" value="https://imgak.mmtcdn.com/flights/assets/media/dt/common/icons/6E.png">
    <input type="hidden" name="flight_number" value="6E-501">
    <input type="hidden" name="flight_index" value="6E|501|IDX">
    <input type="hidden" name="from_code" value="DEL">
    <input type="hidden" name="to_code" value="BOM">
    <input type="hidden" name="departure_time" value="06:15">
    <input type="hidden" name="arrival_time" value="08:35">
    <input type="hidden" name="departure_date" value="2026-12-20">
    <input type="hidden" name="arrival_date" value="2026-12-20">
    <input type="hidden" name="duration" value="2h 20m">
    <input type="hidden" name="stops" value="0">
    <input type="hidden" name="via" value="">
    <input type="hidden" name="price" value="14500">
    <input type="hidden" name="net_fare" value="13800">
    <input type="hidden" name="baggage" value="N">
    <input type="hidden" name="refundable" value="false">
    <input type="hidden" name="tui" value="OW-TUI-99">
    <input type="hidden" name="segments" value="[{&quot;AirlineName&quot;:&quot;IndiGo&quot;,&quot;FlightNo&quot;:&quot;6E-501&quot;}]">
    <input type="hidden" name="connections" value="[]">
  </form>
</div>
</body></html>
''';

void main() {
  group('FlightWebSearchService HTML parsing', () {
    test('parses paired international RT JSON with RS+RT metadata and Mix & Match legs', () {
      final result = FlightWebSearchService.parseSearchHtml(
        _samplePairedHtml,
        tripType: 'roundtrip',
      );

      expect(result.isInternational, isTrue);
      expect(result.tui, 'RS-TUI-123');
      expect(result.pairedItineraries.length, 2);
      expect(result.flights.length, 2);
      expect(result.returnFlights.length, 2);

      final firstCard = result.pairedItineraries.first;
      expect(firstCard.airlineName, 'Air Arabia');
      expect(firstCard.onwardOptions.first.flightNumber, 'G9-161');
      expect(firstCard.onwardOptions.first.via, 'SHJ');
      expect(firstCard.onwardOptions.first.isNextDay, isTrue);

      final pairMeta = firstCard.resolvePair('o2', 'r1');
      expect(pairMeta.pairGross, 164901.0);
      expect(pairMeta.onwardIndex, 'ON-IDX-2');

      final onwardFlight = firstCard.onwardOptions[1].toFlight(
        allocatedPrice: pairMeta.allocOnwardGross,
        netPrice: pairMeta.spOnwardAmount,
        isRefundable: firstCard.isRefundable,
        cabinClass: 'Economy',
        fareType: firstCard.searchFareType,
        overrideIndex: pairMeta.onwardIndex,
        overrideTui: pairMeta.tui,
      );
      expect(onwardFlight.isTotalGroupFare, isTrue);
      expect(onwardFlight.price, 82450.5);

      expect(result.flights.first.airlineName, 'Air Arabia');
      expect(result.flights.first.via, 'SHJ');
      expect(result.flights.first.isTotalGroupFare, isTrue);
      expect(result.flights.first.seatsLeft, 6);
    });

    test('parses One-Way HTML forms with HTML-unescaped JSON & baggage fallback', () {
      final result = FlightWebSearchService.parseSearchHtml(
        _sampleOneWayHtml,
        tripType: 'oneway',
      );

      expect(result.flights.length, 1);
      final flight = result.flights.first;
      expect(flight.airlineCode, '6E');
      expect(flight.airlineName, 'IndiGo');
      expect(flight.flightNumber, '6E-501');
      expect(flight.departureTime, '06:15');
      expect(flight.arrivalTime, '08:35');
      expect(flight.duration, '2h 20m');
      expect(flight.price, 14500.0);
      expect(flight.isTotalGroupFare, isTrue);
      expect(flight.seatsLeft, 4);
      expect(flight.displayBaggage, 'As per Airline');
      expect(flight.segments.length, 1);
    });

    test('parses saved live Benzy HTML fixtures if present in scratch', () {
      final intlFile = File(
        '/Users/apple/.gemini/antigravity/brain/d988d84a-f490-49d7-8440-253a9ef47670/scratch/intl_rt.html',
      );
      if (intlFile.existsSync()) {
        final html = intlFile.readAsStringSync();
        final res = FlightWebSearchService.parseSearchHtml(
          html,
          tripType: 'roundtrip',
        );
        expect(res.isInternational, isTrue);
        expect(res.pairedItineraries.length, 160);
        expect(res.flights.length, 311);
        expect(res.returnFlights.length, 1021);
        expect(res.flights.every((f) => f.airlineName != 'Airline'), isTrue);
      }

      final owFile = File(
        '/Users/apple/.gemini/antigravity/brain/d988d84a-f490-49d7-8440-253a9ef47670/scratch/oneway.html',
      );
      if (owFile.existsSync()) {
        final html = owFile.readAsStringSync();
        final res = FlightWebSearchService.parseSearchHtml(
          html,
          tripType: 'oneway',
        );
        expect(res.flights.length, greaterThanOrEqualTo(100));
        expect(res.flights.first.airlineName, isNot('Airline'));
        expect(res.flights.first.departureTime, isNot('08:00'));
      }
    });
  });

  group('FlightResultsScreen & FlightReviewScreen UI and fare behavior', () {
    testWidgets(
      'displays web-matching Paired Special Fares and switches to overflow-free Mix & Match on 360dp width',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final parsed = FlightWebSearchService.parseSearchHtml(
          _samplePairedHtml,
          tripType: 'roundtrip',
        );
        final fakeNotifier = _FakeFlightNotifier(
          FlightSearchState(
            isLoading: false,
            tui: parsed.tui,
            isInternational: parsed.isInternational,
            flights: parsed.flights,
            returnFlights: parsed.returnFlights,
            pairedItineraries: parsed.pairedItineraries,
            airlines: parsed.airlines,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              flightProvider.overrideWith((ref) => fakeNotifier),
            ],
            child: MaterialApp(
              home: FlightResultsScreen(
                from: const Airport(
                  city: 'Dammam',
                  code: 'DMM',
                  airport: 'King Fahd Intl Airport',
                  country: 'Saudi Arabia',
                ),
                to: const Airport(
                  city: 'Chennai',
                  code: 'MAA',
                  airport: 'Chennai Intl Airport',
                  country: 'India',
                ),
                deptDate: DateTime(2026, 12, 24),
                returnDate: DateTime(2027, 1, 24),
                tripType: 'roundtrip',
                adults: 3,
                children: 0,
                infants: 0,
                cabinClass: 'Economy',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(fakeNotifier.lastFromLabel, 'Dammam (DMM)');
        expect(fakeNotifier.lastToLabel, 'Chennai (MAA)');

        // Web-matching summary & paired international UI
        expect(find.text('Dammam (DMM)'), findsOneWidget);
        expect(find.text('Chennai (MAA)'), findsOneWidget);
        expect(find.text('03 Travellers'), findsOneWidget);
        expect(find.text('MODIFY SEARCH'), findsOneWidget);
        expect(find.text('Filters & Sort'), findsOneWidget);
        expect(find.text('Best Value'), findsOneWidget);
        expect(find.text('Cheapest'), findsOneWidget);
        expect(find.text('Fastest'), findsOneWidget);
        expect(find.text('Showing 2 flights'), findsOneWidget);
        expect(find.text('Paired Special Fares'), findsOneWidget);
        expect(find.text('Mix & Match Columns'), findsOneWidget);
        expect(find.text('BEST VALUE'), findsOneWidget);
        expect(find.text('Air Arabia'), findsWidgets);
        expect(find.text('G9-161'), findsOneWidget);
        expect(find.text('1 Stop, Via SHJ'), findsWidgets);
        expect(find.text('₹1,63,580'), findsOneWidget);

        // Toggle leg radio option on first paired card -> updates price dynamically
        await tester.ensureVisible(find.text('09:25'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('09:25'));
        await tester.pumpAndSettle();
        expect(find.text('₹1,64,901'), findsOneWidget);

        // Scroll all the way back up to controls & test sorting ('Fastest' moves Oman Air first)
        await tester.drag(find.byType(ListView), const Offset(0, 1000));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Fastest'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Fastest'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('₹1,70,784'), findsOneWidget);

        // Switch back to Cheapest and switch to Mix & Match Columns on narrow 360dp screen
        await tester.ensureVisible(find.text('Cheapest'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cheapest'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Mix & Match Columns'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mix & Match Columns'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.text('DMM → MAA'), findsNWidgets(2));
        expect(find.text('MAA → DMM'), findsOneWidget);
        expect(find.text('TOTAL ROUND TRIP'), findsOneWidget);
        expect(find.text('₹1,63,580'), findsOneWidget);
        expect(find.text('total for 3 travelers'), findsWidgets);
        expect(find.text('VIEW FARE'), findsOneWidget);
        expect(find.text('Continue'), findsOneWidget);
      },
    );

    testWidgets('FlightReviewScreen does not multiply total group fares by passenger count',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const onward = Flight(
        flightId: 'ON-1',
        airlineCode: 'G9',
        airlineName: 'Air Arabia',
        flightNumber: 'G9-161',
        aircraftType: 'A320',
        fromCode: 'DMM',
        toCode: 'MAA',
        departureTime: '04:45',
        arrivalTime: '03:00',
        duration: '19h 45m',
        stops: 1,
        via: 'SHJ',
        price: 81790,
        netFare: 79000,
        isRefundable: false,
        index: 'IDX-1',
        fareType: 'RS',
        cabinClass: 'Economy',
        isTotalGroupFare: true,
        tui: 'RS-TUI-123',
      );
      const ret = Flight(
        flightId: 'RET-1',
        airlineCode: 'G9',
        airlineName: 'Air Arabia',
        flightNumber: 'G9-472',
        aircraftType: 'A320',
        fromCode: 'MAA',
        toCode: 'DMM',
        departureTime: '03:40',
        arrivalTime: '08:45',
        duration: '7h 35m',
        stops: 1,
        via: 'SHJ',
        price: 81790,
        netFare: 79000,
        isRefundable: false,
        index: 'IDX-2',
        fareType: 'RS',
        cabinClass: 'Economy',
        isTotalGroupFare: true,
        tui: 'RS-TUI-123',
      );

      final passengers = [
        Passenger(firstName: 'A', lastName: 'One', type: 'Adult'),
        Passenger(firstName: 'B', lastName: 'Two', type: 'Adult'),
        Passenger(firstName: 'C', lastName: 'Three', type: 'Adult'),
      ];

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: FlightReviewScreen(
              flight: onward,
              returnFlight: ret,
              tui: 'RS-TUI-123',
              passengers: passengers,
              contact: const {'email': 'test@example.com', 'phone': '9999999999'},
              deptDate: DateTime(2026, 12, 24),
              selectedSeats: const [],
              addonsTotal: 0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Should show single onward 81,790 + return 81,790 + 250 fee = 1,63,830
      expect(find.text('₹81,790'), findsNWidgets(2));
      expect(find.text('₹1,63,830'), findsWidgets);
    });

    test('FlightFilterCatalog computes stops prices, fare counts, airlines & hubs accurately', () {
      final parsed = FlightWebSearchService.parseSearchHtml(
        _samplePairedHtml,
        tripType: 'roundtrip',
      );
      final catalog = FlightFilterCatalog.fromResults(
        pairedItineraries: parsed.pairedItineraries,
        onwardFlights: parsed.flights,
        returnFlights: parsed.returnFlights,
        usePairedMode: true,
      );

      expect(catalog.nonStopMin, isNull);
      expect(catalog.oneStopMin, 163580.0);
      expect(catalog.onePlusMin, 163580.0);
      expect(catalog.refundableCount, 1);
      expect(catalog.nonRefundableCount, 1);
      expect(catalog.minPrice, 163580.0);
      expect(catalog.maxPrice, 170784.0);
      expect(catalog.airlines.map((a) => a.name).toList(), ['Air Arabia', 'Oman Air']);
      expect(catalog.connectingAirports.map((h) => h.cityName).toList(), ['Muscat', 'Sharjah']);
    });

    testWidgets(
      'Web-matching Filters & Sort drawer renders cleanly at 360dp and applies multi-criteria filters',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final parsed = FlightWebSearchService.parseSearchHtml(
          _samplePairedHtml,
          tripType: 'roundtrip',
        );
        final fakeNotifier = _FakeFlightNotifier(
          FlightSearchState(
            isLoading: false,
            tui: parsed.tui,
            isInternational: parsed.isInternational,
            flights: parsed.flights,
            returnFlights: parsed.returnFlights,
            pairedItineraries: parsed.pairedItineraries,
            airlines: parsed.airlines,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              flightProvider.overrideWith((ref) => fakeNotifier),
            ],
            child: MaterialApp(
              home: FlightResultsScreen(
                from: const Airport(
                  city: 'Dammam',
                  code: 'DMM',
                  airport: 'King Fahd Intl Airport',
                  country: 'Saudi Arabia',
                ),
                to: const Airport(
                  city: 'Chennai',
                  code: 'MAA',
                  airport: 'Chennai Intl Airport',
                  country: 'India',
                ),
                deptDate: DateTime(2026, 12, 24),
                returnDate: DateTime(2027, 1, 24),
                tripType: 'roundtrip',
                adults: 3,
                children: 0,
                infants: 0,
                cabinClass: 'Economy',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open right-side Filters & Sort drawer
        await tester.tap(find.text('Filters & Sort'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final drawer = find.byType(FlightFilterDrawer);
        expect(drawer, findsOneWidget);

        // Verify top sections matching web Screenshots 1 & 2
        expect(find.descendant(of: drawer, matching: find.text('Reset All')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Sort By')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Stops')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Non Stop')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Fare Type')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Refundable')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Non-Refundable')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Departure Times')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('From DMM')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Arrival Times')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('At MAA')), findsOneWidget);

        // Scroll drawer down to verify Airlines, Price Range & Connecting Airports
        final drawerList = find.descendant(of: drawer, matching: find.byType(ListView));
        await tester.drag(drawerList, const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.descendant(of: drawer, matching: find.text('Airlines')), findsOneWidget);
        expect(
          find.descendant(of: drawer, matching: find.text('Show Multi-Airline Itineraries')),
          findsOneWidget,
        );
        expect(find.descendant(of: drawer, matching: find.text('Air Arabia (1)')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Oman Air (1)')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Price Range')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Connecting Airports')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Muscat')), findsOneWidget);
        expect(find.descendant(of: drawer, matching: find.text('Sharjah')), findsOneWidget);

        // Filter by Connecting Airport = Muscat -> only Oman Air should remain
        final muscatFinder = find.descendant(of: drawer, matching: find.text('Muscat'));
        await tester.ensureVisible(muscatFinder);
        await tester.pumpAndSettle();
        await tester.tap(muscatFinder);
        await tester.pumpAndSettle();
        await tester.tap(find.descendant(of: drawer, matching: find.text('Apply Filters')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.text('Showing 1 flight'), findsOneWidget);
        expect(find.text('Filters & Sort (1)'), findsOneWidget);
        expect(find.text('Oman Air'), findsWidgets);
        expect(find.text('Air Arabia'), findsNothing);

        // Tap inline Reset -> restores both flights
        await tester.tap(find.text('Reset'));
        await tester.pumpAndSettle();
        expect(find.text('Showing 2 flights'), findsOneWidget);
      },
    );

    test('FlightWebReviewService.parseReviewHtml extracts live fares, policy rows, specs & tiers', () {
      const sampleReviewHtml = '''
        <form id="bookingForm">
          <input type="hidden" name="tui" value="SP-LIVE-TUI-777">
        </form>
        <div>Live Airline Fare Update <p>Updated by airline.</p>
          Previous Fare: <del>₹ 41,913</del> Updated Live Fare: <strong>₹ 42,062</strong>
        </div>
        <div class="spec-col"><div class="spec-col-title">Aircraft</div><div class="spec-col-value">Airbus A321neo</div></div>
        <div class="spec-col"><div class="spec-col-title">Check-In Baggage</div><div class="spec-col-value">Adult - 30 Kg</div></div>
        <div class="spec-col"><div class="spec-col-title">Cabin Baggage</div><div class="spec-col-value">Adult - 7 Kg</div></div>
        <table id="cancellationPolicyTable">
          <tbody>
            <tr><td>0-24 Hours</td><td>₹ 4,500</td><td>₹ 3,200 + Diff</td></tr>
          </tbody>
        </table>
        <div id="sectorContainer_onward">
          <div id="fareTierCard_onward_Value">
            <div>₹ 42,062 <span>per person</span></div>
            <div>Checked Baggage : <strong>30 Kg</strong></div>
            <div>Carry-on Baggage : <strong>7 Kg</strong></div>
          </div>
        </div>
        <span id="summaryBaseFare">33,145</span>
        <span id="summaryTaxes">8,917</span>
        <span id="summaryTotalAmount">42,062</span>
        <span id="dispAppliedSavings">144</span>
      ''';

      final parsed = FlightWebReviewService.parseReviewHtml(sampleReviewHtml);
      expect(parsed.tui, 'SP-LIVE-TUI-777');
      expect(parsed.fareUpdated, isTrue);
      expect(parsed.oldFare, 41913);
      expect(parsed.newFare, 42062);
      expect(parsed.baseFare, 33145);
      expect(parsed.taxes, 8917);
      expect(parsed.totalAmount, 42062);
      expect(parsed.displayDiscount, 144);
      expect(parsed.aircraft, 'Airbus A321neo');
      expect(parsed.checkinBaggage, 'Adult - 30 Kg');
      expect(parsed.cancellationPolicy.length, 1);
      expect(parsed.cancellationPolicy.first.cancellationFee, '₹ 4,500');
      expect(parsed.onwardTiers.length, 1);
      expect(parsed.onwardTiers.first.pricePerPax, 42062);
    });

    testWidgets(
      'PassengerDetailsScreen matches web /flight/review UI and updates fare on insurance/promo at 360dp',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const onward = Flight(
          flightId: 'OV-1',
          airlineCode: 'OV',
          airlineName: 'SalamAir',
          flightNumber: 'OV-212',
          aircraftType: 'Airbus A321',
          fromCode: 'DMM',
          toCode: 'BOM',
          departureTime: '11:25',
          arrivalTime: '04:35',
          departureDate: '2026-12-24',
          arrivalDate: '2026-12-25',
          duration: '14h 40m',
          stops: 1,
          via: 'MCT',
          price: 21031,
          netFare: 20500,
          isRefundable: true,
          index: 'OV-IDX-1',
          fareType: 'RS',
          cabinClass: 'Economy',
          baggage: '30 Kg',
          isTotalGroupFare: true,
          tui: 'OV-TUI-1',
        );
        const ret = Flight(
          flightId: 'OV-2',
          airlineCode: 'OV',
          airlineName: 'SalamAir',
          flightNumber: 'OV-762',
          aircraftType: 'Airbus A321',
          fromCode: 'BOM',
          toCode: 'DMM',
          departureTime: '05:25',
          arrivalTime: '17:30',
          departureDate: '2027-01-24',
          arrivalDate: '2027-01-24',
          duration: '14h 35m',
          stops: 1,
          via: 'MCT',
          price: 21031,
          netFare: 20500,
          isRefundable: true,
          index: 'OV-IDX-2',
          fareType: 'RS',
          cabinClass: 'Economy',
          baggage: '30 Kg',
          isTotalGroupFare: true,
          tui: 'OV-TUI-1',
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: PassengerDetailsScreen(
                flight: onward,
                returnFlight: ret,
                tui: 'OV-TUI-1',
                adults: 1,
                children: 0,
                infants: 0,
                deptDate: DateTime(2026, 12, 24),
                returnDate: DateTime(2027, 1, 24),
                cabinClass: 'Economy',
                pairedGrossFare: 42062,
                isInternational: true,
                enableLiveRevalidation: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Review Your Flight Itinerary'), findsOneWidget);
        expect(find.text('1. Flight Selected'), findsOneWidget);
        expect(find.text('2. Review & Pax Details'), findsOneWidget);
        expect(find.text('3. Add-on Services'), findsOneWidget);
        expect(find.text('4. Payment'), findsOneWidget);
        expect(find.text('Please Sign In with Mobile OTP to Complete Booking'), findsOneWidget);
        expect(find.text('Sign In with OTP'), findsOneWidget);

        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();

        expect(find.text('Review your flight details'), findsOneWidget);
        expect(find.text('< Back to Search'), findsOneWidget);
        expect(find.text('Dammam → Mumbai'), findsOneWidget);
        expect(find.text('₹ 42,062'), findsWidgets);

        // Scroll to Safety & Insurance and add Travel Insurance (+199 -> 42,261)
        await tester.scrollUntilVisible(
          find.text('Travel Insurance'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Travel Insurance'));
        await tester.pumpAndSettle();
        expect(find.text('₹ 42,261'), findsWidgets);

        // Scroll to Promo Code & select VOYOGO500 (-500 -> 41,761)
        final voyogoPromo = find.text('VOYOGO500');
        await tester.scrollUntilVisible(
          voyogoPromo,
          400,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(voyogoPromo);
        await tester.pumpAndSettle();
        expect(find.text('₹ 41,761'), findsWidgets);
      },
    );
  });
}
