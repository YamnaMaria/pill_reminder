import 'package:flutter_test/flutter_test.dart';
import 'package:pill_reminder/app/app.dart';

void main() {
  testWidgets('WellnestApp opens splash and navigates to MainShell', (
      WidgetTester tester,
      ) async {
    await tester.pumpWidget(const WellnestApp());

    // Verify splash screen renders.
    expect(find.text('HydroDose'), findsOneWidget);
    expect(find.text('Pill & Water Tracker'), findsOneWidget);

    // Advance past the 1500ms splash delay into MainShell.
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 300));

    // Verify all 5 bottom navigation tabs render cleanly.
    for (final label in ['Today', 'Water', 'Pills', 'Insights', 'You']) {
      expect(find.text(label), findsOneWidget);
    }

    // Switch through tabs without throwing.
    for (final label in ['Water', 'Pills', 'Insights', 'You', 'Today']) {
      await tester.tap(find.text(label));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    }
  });
}