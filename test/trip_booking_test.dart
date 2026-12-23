import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/app.dart';
import 'package:tdb_shuttle_mobile/state/selection_store.dart';
import 'package:tdb_shuttle_mobile/util/clock.dart';

// 23 Dec 2026, 09:00 IST: the 4, 6 and 8 AM buses have already left.
// Seeded seats left, by departure: 4 AM 40, 6 AM 0, 8 AM 22, 10 AM 10,
// 12 PM 3, 2 PM 18, 4 PM 0, 6 PM 32, 8 PM 12, 10 PM 40.
final clock = Clock(() => DateTime.utc(2026, 12, 23, 3, 30));

MockShuttleApi instantApi({double failureRate = 0}) => MockShuttleApi(
      failureRate: failureRate,
      minDelay: Duration.zero,
      maxDelay: Duration.zero,
      clock: clock,
    );

Future<void> pumpApp(
  WidgetTester tester,
  MockShuttleApi api, {
  SelectionStore? store,
}) async {
  await tester.pumpWidget(ShuttleApp(
    api: api,
    clock: clock,
    selectionStore: store ?? MemorySelectionStore(),
  ));
  await tester.pumpAndSettle();
}

/// The visible screen's vertical list. Rows far down are only built once
/// they are scrolled near the screen, so scroll before looking for them.
final _verticalList = find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down);

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 100, scrollable: _verticalList.first);
  await tester.pumpAndSettle();
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await scrollTo(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> openTrip(WidgetTester tester, String time) async {
  await tapAndSettle(tester, find.text('Nilakkal – Pamba'));
  await tapAndSettle(tester, find.text(time));
}

void main() {
  testWidgets('shows the day\'s trips with departure time and seats left',
      (tester) async {
    await pumpApp(tester, instantApi());
    expect(find.text('Choose a route to see the buses.'), findsOneWidget);

    await tapAndSettle(tester, find.text('Nilakkal – Pamba'));

    expect(find.text('Departed'), findsNWidgets(3)); // 4, 6 and 8 AM
    await scrollTo(tester, find.text('10:00 AM'));
    expect(find.text('10 of 40 seats left'), findsOneWidget);
    await scrollTo(tester, find.text('4:00 PM'));
    expect(find.text('Full'), findsOneWidget);
  });

  testWidgets('booking 3 seats on a trip with 10 remaining shows 7 remaining',
      (tester) async {
    await pumpApp(tester, instantApi());
    await openTrip(tester, '10:00 AM');

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Pilgrim name'), 'Ravi Kumar');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone number'), '9876543210');
    await tapAndSettle(tester, find.byTooltip('Add a seat'));
    await tapAndSettle(tester, find.byTooltip('Add a seat'));
    await tapAndSettle(tester, find.text('Book 3 seats'));

    expect(find.text('Pilgrim shuttle buses'), findsOneWidget);
    expect(find.text('7 of 40 seats left'), findsOneWidget);
    expect(find.textContaining('Booked 3 seats'), findsOneWidget);
  });

  testWidgets('the form does not allow more seats than remain on the trip',
      (tester) async {
    await pumpApp(tester, instantApi());
    await openTrip(tester, '12:00 PM'); // 3 seats left

    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byTooltip('Add a seat'));
      await tester.pump();
    }

    expect(find.text('Book 3 seats'), findsOneWidget);
    final add = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.add));
    expect(add.onPressed, isNull);
  });

  testWidgets('the form is validated before it is sent', (tester) async {
    await pumpApp(tester, instantApi());
    await openTrip(tester, '10:00 AM');

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone number'), '12345');
    await tapAndSettle(tester, find.text('Book 1 seat'));

    expect(find.text("Enter the pilgrim's name"), findsOneWidget);
    expect(find.text('Enter a 10-digit Indian mobile number'), findsOneWidget);
    expect(find.text('Book seats'), findsOneWidget); // still on the form
  });

  testWidgets('full and departed trips cannot be opened', (tester) async {
    await pumpApp(tester, instantApi());
    await openTrip(tester, '4:00 AM'); // departed
    expect(find.text('Book seats'), findsNothing);

    await tapAndSettle(tester, find.text('4:00 PM')); // full
    expect(find.text('Book seats'), findsNothing);
  });

  testWidgets('a failed call shows an error and Retry recovers',
      (tester) async {
    final api = instantApi(failureRate: 1);
    await pumpApp(tester, api);
    expect(find.textContaining('Network problem'), findsOneWidget);

    api.failureRate = 0;
    await tapAndSettle(tester, find.text('Retry'));

    expect(find.text('Nilakkal – Pamba'), findsOneWidget);
  });

  testWidgets('a failed booking keeps the form open with the error',
      (tester) async {
    final api = instantApi();
    await pumpApp(tester, api);
    await openTrip(tester, '10:00 AM');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Pilgrim name'), 'Ravi Kumar');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone number'), '9876543210');

    api.failureRate = 1;
    await tapAndSettle(tester, find.text('Book 1 seat'));

    expect(find.text('Book seats'), findsOneWidget);
    expect(find.textContaining('Network problem'), findsOneWidget);
    expect(find.text('Ravi Kumar'), findsOneWidget);
  });

  testWidgets('back is blocked while a booking is in flight, so it is not lost',
      (tester) async {
    final api = MockShuttleApi(
      failureRate: 0,
      minDelay: const Duration(seconds: 1),
      maxDelay: const Duration(seconds: 1),
      clock: clock,
    );
    await pumpApp(tester, api);
    await openTrip(tester, '10:00 AM');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Pilgrim name'), 'Ravi Kumar');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone number'), '9876543210');

    await tester.tap(find.text('Book 1 seat'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Sending your booking. Please stay on this screen.'),
        findsOneWidget);

    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Book seats'), findsOneWidget); // still on the form

    await tester.pumpAndSettle(); // the reply arrives
    expect(find.text('Pilgrim shuttle buses'), findsOneWidget);
    expect(find.text('9 of 40 seats left'), findsOneWidget);
  });

  testWidgets('a date with no buses says so', (tester) async {
    await pumpApp(tester, instantApi());
    await tapAndSettle(tester, find.text('Pathanamthitta – Pamba'));
    await tapAndSettle(tester, find.text('Tomorrow'));

    expect(find.text('No buses on this date. Try another day.'), findsOneWidget);
  });
}
