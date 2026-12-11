import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voyogo_app/main.dart';

void main() {
  testWidgets('VoyogoApp launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: VoyogoApp()));
    expect(find.text('Search Flights'), findsOneWidget);
  });
}
