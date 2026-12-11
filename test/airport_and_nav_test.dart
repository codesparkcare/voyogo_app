import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voyogo_app/features/flight/presentation/airport_picker_sheet.dart';
import 'package:voyogo_app/features/flight/services/airport_catalog_service.dart';
import 'package:voyogo_app/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AirportCatalogService', () {
    test('finds DMM (Dammam) and international terminals', () async {
      final results = await AirportCatalogService.instance.search('dmm');
      expect(results, isNotEmpty);
      expect(results.first.code, 'DMM');
      expect(results.first.country, 'Saudi Arabia');

      final intl = await AirportCatalogService.instance.search(
        'london',
        scope: AirportScope.international,
      );
      expect(intl.any((a) => a.code == 'LHR'), isTrue);
      expect(intl.every((a) => !a.isDomestic), isTrue);
    });

    test('finds domestic Indian terminals including regional & Ayodhya', () async {
      final domestic = await AirportCatalogService.instance.search(
        'ayodhya',
        scope: AirportScope.domestic,
      );
      expect(domestic.any((a) => a.code == 'AYJ'), isTrue);
      expect(domestic.every((a) => a.isDomestic), isTrue);

      final mysore = await AirportCatalogService.instance.search('myq');
      expect(mysore.first.code, 'MYQ');
    });

    test('returns popular destinations including DEL and DMM', () async {
      final popular = await AirportCatalogService.instance.getPopular();
      expect(popular.any((a) => a.code == 'DEL'), isTrue);
      expect(popular.any((a) => a.code == 'DMM'), isTrue);
    });
  });

  testWidgets('VoyogoNavDrawer matches website nav menu items', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: VoyogoApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap hamburger menu icon on HomeScreen
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Login / Sign Up'), findsOneWidget);
    expect(find.text('ALL TRAVEL SERVICES'), findsOneWidget);
    expect(find.text('Flights'), findsNWidgets(2));
    expect(find.text('Hotels'), findsNWidgets(2));
    expect(find.text('Holidays'), findsOneWidget);
    expect(find.text('Visas'), findsOneWidget);
    expect(find.text('Forex'), findsOneWidget);
    expect(find.text('Cruises'), findsOneWidget);
    expect(find.text('Cabs'), findsOneWidget);
    expect(find.text('Franchise Partner'), findsOneWidget);
    expect(find.text('Voyogo Business'), findsOneWidget);
    expect(find.text('24X7 CUSTOMER SUPPORT'), findsOneWidget);
    expect(find.text('+91 8098999096'), findsOneWidget);
    expect(find.text('support@voyogos.com'), findsOneWidget);
  });

  testWidgets('AirportPickerSheet finds DMM on search', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: AirportPickerSheet(
              title: 'Select Departure City',
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('POPULAR DESTINATIONS'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'dmm');
    await tester.pumpAndSettle();

    expect(find.text('DMM'), findsOneWidget);
    expect(find.text('King Fahad International'), findsOneWidget);
  });
}
