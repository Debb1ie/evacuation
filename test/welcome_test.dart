import 'package:flutter_test/flutter_test.dart';
import 'package:marikina_flood_forecast/main.dart';

void main() {
  testWidgets('shows welcome screen on launch', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Welcome!'), findsOneWidget);
  });
}