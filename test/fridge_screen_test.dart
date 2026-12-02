import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_fridge/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    // Skip the first-launch wiggle.
    SharedPreferences.setMockInitialValues({'fridge-seen': true});
  });

  Future<void> pumpApp(WidgetTester tester) async {
    // An iPhone 17 Pro.
    tester.view
      ..physicalSize = const Size(1206, 2622)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MyFridgeApp());
  }

  testWidgets('a tap opens and closes the door', (tester) async {
    await pumpApp(tester);
    expect(find.text('Drag the handle to open'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Open fridge'));
    await tester.pumpAndSettle();
    expect(find.text('Tap food, or a drawer to pull it out'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Close fridge'));
    await tester.pumpAndSettle();
    expect(find.text('Drag the handle to open'), findsOneWidget);
  });

  testWidgets('tapping a food opens its sheet, and Close puts it back', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Open fridge'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Avocado'));
    await tester.pumpAndSettle();
    expect(find.text('Ripening'), findsOneWidget);
    expect(find.textContaining('Remind me'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Ripening'), findsNothing);
  });

  testWidgets('the door stays open while a food is out of the fridge', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Open fridge'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Avocado'));
    await tester.pump();
    // Straight away, before the sheet is up, drag across the open door.
    await tester.dragFrom(const Offset(380, 600), const Offset(-250, 0));
    await tester.pumpAndSettle();

    expect(find.text('Tap food, or a drawer to pull it out'), findsOneWidget);
  });

  testWidgets('a food in a drawer can be reached once the drawer is out', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Open fridge'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Pull out the left drawer'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Lettuce'));
    await tester.pumpAndSettle();

    expect(find.text('Eat it today'), findsOneWidget);
  });
}
