import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/models.dart';
import 'package:tdb_shuttle_mobile/api/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/app.dart';
import 'package:tdb_shuttle_mobile/state/selection_store.dart';
import 'package:tdb_shuttle_mobile/util/clock.dart';

const _phone = '9876543210';

// The 10:00 AM IST Nilakkal bus on 23 Dec 2026, 10 of 40 seats left.
const _tenAm = 'NLK-PMB-20261223-1000';

/// 23 Dec 2026, 09:00 IST, unless a test moves it on.
DateTime now = DateTime.utc(2026, 12, 23, 3, 30);
final clock = Clock(() => now);

/// Every call takes a second, so a test can look at the screen while a
/// request is still on its way.
MockShuttleApi slowApi() => MockShuttleApi(
  failureRate: 0,
  minDelay: const Duration(seconds: 1),
  maxDelay: const Duration(seconds: 1),
  clock: clock,
);

/// Runs a call on the server directly (not through the app).
Future<T> onServer<T>(WidgetTester tester, Future<T> call) async {
  await tester.pump(const Duration(seconds: 2)); // lets its timer fire
  return call;
}

Future<Booking> bookTenAm(WidgetTester tester, MockShuttleApi api) => onServer(
  tester,
  api.createBooking(
    const BookingRequest(
      tripId: _tenAm,
      name: 'Ravi Kumar',
      phone: _phone,
      seats: 2,
    ),
  ),
);

Future<void> pumpApp(WidgetTester tester, MockShuttleApi api) async {
  await tester.pumpWidget(
    ShuttleApp(api: api, clock: clock, selectionStore: MemorySelectionStore()),
  );
  await tester.pumpAndSettle();
}

Future<void> openMyBookings(
  WidgetTester tester, {
  String phone = _phone,
}) async {
  await tester.tap(find.byTooltip('My bookings'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField), phone);
  await tester.tap(find.text('Show my bookings'));
  await tester.pumpAndSettle();
}

final _cancelButton = find.widgetWithText(OutlinedButton, 'Cancel booking');

/// Taps Cancel on the booking and confirms in the dialog.
Future<void> cancelAndConfirm(WidgetTester tester) async {
  await tester.tap(_cancelButton);
  await tester.pumpAndSettle();
  expect(find.text('Cancel this booking?'), findsOneWidget);
  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Cancel booking'),
    ),
  );
}

/// Lets the server answer the request in flight (each takes a second; a
/// settle alone stops early while nothing on screen is animating).
Future<void> serverReplies(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<BookingStatus> statusOnServer(
  WidgetTester tester,
  MockShuttleApi api,
) async {
  final failureRate = api.failureRate;
  api.failureRate = 0;
  final bookings = await onServer(tester, api.getBookings(_phone));
  api.failureRate = failureRate;
  return bookings.single.status;
}

void main() {
  setUp(() => now = DateTime.utc(2026, 12, 23, 3, 30));

  testWidgets('a pilgrim sees their bookings by phone number, in IST', (
    tester,
  ) async {
    final api = slowApi();
    await bookTenAm(tester, api);
    await pumpApp(tester, api);

    await openMyBookings(tester);

    expect(find.text('Nilakkal – Pamba'), findsOneWidget);
    expect(find.text('Wed 23 Dec, 10:00 AM IST'), findsOneWidget);
    expect(find.text('2 seats · Booking ID TDB00001'), findsOneWidget);
    expect(find.text('Booked'), findsOneWidget);
    expect(_cancelButton, findsOneWidget);
  });

  testWidgets('another phone number has no bookings', (tester) async {
    final api = slowApi();
    await bookTenAm(tester, api);
    await pumpApp(tester, api);

    await openMyBookings(tester, phone: '9000000001');

    expect(find.text('No bookings for +91 9000000001.'), findsOneWidget);
  });

  testWidgets('cancelling shows the booking as cancelled at once and '
      'gives the seats back', (tester) async {
    final api = slowApi();
    await bookTenAm(tester, api);
    await pumpApp(tester, api);
    await tester.tap(find.text('Nilakkal – Pamba'));
    await tester.pumpAndSettle();
    await openMyBookings(tester);

    await cancelAndConfirm(tester);
    await tester.pump(const Duration(milliseconds: 300)); // server still busy

    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Confirming the cancellation…'), findsOneWidget);
    expect(_cancelButton, findsNothing);

    await serverReplies(tester);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Confirming the cancellation…'), findsNothing);
    expect(await statusOnServer(tester, api), BookingStatus.cancelled);

    await tester.pageBack();
    await serverReplies(tester); // the trip list refreshes quietly
    await tester.scrollUntilVisible(
      find.text('10:00 AM'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('10 of 40 seats left'), findsOneWidget);
  });

  testWidgets('the freed seats are fetched as soon as the cancel is confirmed, '
      'so a failed refresh on the way back does not hide them', (tester) async {
    final api = slowApi();
    await bookTenAm(tester, api);
    await pumpApp(tester, api);
    await tester.tap(find.text('Nilakkal – Pamba'));
    await tester.pumpAndSettle();
    await openMyBookings(tester);
    await cancelAndConfirm(tester);
    await serverReplies(tester); // the cancel
    await serverReplies(tester); // the trip list fetching the freed seats

    api.failureRate = 1; // the refresh on the way back fails
    await tester.pageBack();
    await serverReplies(tester);
    await tester.scrollUntilVisible(
      find.text('10:00 AM'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('10 of 40 seats left'), findsOneWidget);
  });

  testWidgets('if cancelling fails, the booking returns to booked and an '
      'error is shown', (tester) async {
    final api = slowApi();
    await bookTenAm(tester, api);
    await pumpApp(tester, api);
    await openMyBookings(tester);

    api
      ..failureRate = 1
      ..lostResponseRate = 0; // the request never arrived
    await cancelAndConfirm(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Cancelled'), findsOneWidget);

    await serverReplies(tester);

    expect(find.text('Booked'), findsOneWidget);
    expect(find.text('Cancelled'), findsNothing);
    expect(
      find.textContaining("Couldn't confirm the cancellation"),
      findsOneWidget,
    );
    expect(_cancelButton, findsOneWidget);
    expect(await statusOnServer(tester, api), BookingStatus.confirmed);

    api.failureRate = 0;
    await cancelAndConfirm(tester); // trying again works
    await serverReplies(tester);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.textContaining("Couldn't"), findsNothing);
  });

  testWidgets('a booking for a bus that has left has no cancel action, and '
      'says why', (tester) async {
    final api = slowApi();
    await bookTenAm(tester, api);
    now = DateTime.utc(2026, 12, 23, 5); // 10:30 AM IST
    await pumpApp(tester, api);

    await openMyBookings(tester);

    expect(find.text('Departed'), findsOneWidget);
    expect(_cancelButton, findsNothing);
    expect(
      find.text(
        "This bus left at 10:00 AM IST, so this booking can't be cancelled.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('after booking, the snackbar opens the booking in My bookings', (
    tester,
  ) async {
    final api = slowApi();
    await pumpApp(tester, api);
    await tester.tap(find.text('Nilakkal – Pamba'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('10:00 AM'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('10:00 AM'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Pilgrim name'),
      'Ravi Kumar',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone number'),
      _phone,
    );
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(SnackBarAction, 'My bookings'));
    await tester.pumpAndSettle();

    expect(find.text('Wed 23 Dec, 10:00 AM IST'), findsOneWidget);
    expect(find.text('1 seat · Booking ID TDB00001'), findsOneWidget);
  });

  group('review', () {
    Future<void> backToTrips(WidgetTester tester) async {
      await tester.pageBack();
      await serverReplies(tester);
    }

    testWidgets('opening My bookings again refreshes it without an error', (
      tester,
    ) async {
      final api = slowApi();
      await bookTenAm(tester, api);
      await pumpApp(tester, api);
      await openMyBookings(tester);
      await backToTrips(tester);

      await tester.tap(find.byTooltip('My bookings'));
      await serverReplies(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('2 seats · Booking ID TDB00001'), findsOneWidget);
    });

    testWidgets('a cancel that fails after the pilgrim left still shows its '
        'error when they come back', (tester) async {
      final api = slowApi();
      await bookTenAm(tester, api);
      await pumpApp(tester, api);
      await openMyBookings(tester);

      api
        ..failureRate = 1
        ..lostResponseRate = 0;
      await cancelAndConfirm(tester);
      await tester.pump(const Duration(milliseconds: 300));
      await backToTrips(tester); // the cancel fails meanwhile
      api.failureRate = 0;

      await tester.tap(find.byTooltip('My bookings'));
      await serverReplies(tester);

      expect(find.text('Booked'), findsOneWidget);
      expect(
        find.textContaining("Couldn't confirm the cancellation"),
        findsOneWidget,
      );
    });

    testWidgets('cancelling a booking already cancelled at the counter '
        'succeeds and the trip list shows the seats once', (tester) async {
      final api = slowApi();
      final booking = await bookTenAm(tester, api);
      await pumpApp(tester, api);
      await tester.tap(find.text('Nilakkal – Pamba'));
      await tester.pumpAndSettle();
      await openMyBookings(tester);

      // Cancelled at the counter; this screen still shows it as booked.
      await onServer(tester, api.cancelBooking(booking.id));
      await cancelAndConfirm(tester);
      await serverReplies(tester); // the cancel
      await serverReplies(tester); // the trip list fetching the freed seats
      api.failureRate = 1; // and the refresh on the way back fails
      await backToTrips(tester);

      await tester.scrollUntilVisible(
        find.text('10:00 AM'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('10 of 40 seats left'), findsOneWidget);
    });

    testWidgets('opening My bookings hides the booking snackbar', (
      tester,
    ) async {
      final api = slowApi();
      await pumpApp(tester, api);
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .showSnackBar(
            SnackBar(
              content: const Text('Booked'),
              action: SnackBarAction(label: 'My bookings', onPressed: () {}),
            ),
          );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('My bookings'));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsNothing);
    });
  });
}
