
import 'package:flutter_test/flutter_test.dart';
import 'package:pill_reminder/app/app.dart';

void main() {
  testWidgets(
    'WellnestApp opens splash and navigates through all tabs',
        (WidgetTester tester) async {
      await tester.pumpWidget(const WellnestApp());

      // Verify splash screen.
      expect(find.text('HydroDose'), findsOneWidget);
      expect(find.text('Pill & Water Tracker'), findsOneWidget);

      // Advance past splash delay.
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify bottom navigation.
      for (final label in [
        'Today',
        'Water',
        'Pills',
        'Insights',
        'Health',
      ]) {
        expect(find.text(label), findsOneWidget);
      }

      // Switch through tabs.
      for (final label in [
        'Water',
        'Pills',
        'Insights',
        'Health',
        'Today',
      ]) {
        await tester.tap(find.text(label));
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.takeException(), isNull);
      }
    },
  );
}
