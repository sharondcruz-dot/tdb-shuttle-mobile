import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/app.dart';
import 'package:tdb_shuttle_mobile/state/selection_store.dart';
import 'package:tdb_shuttle_mobile/util/clock.dart';

// 23 Dec 2026, 09:00 IST. The 10:00 AM Nilakkal bus has 10 of 40 seats left.
final clock = Clock(() => DateTime.utc(2026, 12, 23, 3, 30));

const _phone = '9876543210';

MockShuttleApi slowApi() => MockShuttleApi(
  failureRate: 0,
  minDelay: const Duration(seconds: 1),
  maxDelay: const Duration(seconds: 1),
  clock: clock,
);

MockShuttleApi instantApi() => MockShuttleApi(
  failureRate: 0,
  minDelay: Duration.zero,
  maxDelay: Duration.zero,
  clock: clock,
);

/// Opens the booking form for the 10:00 AM trip and fills it in.
Future<void> openFilledForm(WidgetTester tester, MockShuttleApi api) async {
  await tester.pumpWidget(
    ShuttleApp(api: api, clock: clock, selectionStore: MemorySelectionStore()),
  );
  await tester.pumpAndSettle();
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
}

final _bookButton = find.byType(FilledButton);

Future<void> tapBook(WidgetTester tester) async {
  await tester.ensureVisible(_bookButton);
  await tester.tap(_bookButton);
}

/// What the server holds for the pilgrim, asked directly (not via the app).
Future<int> bookingsOnServer(WidgetTester tester, MockShuttleApi api) async {
  final failureRate = api.failureRate;
  api.failureRate = 0;
  final bookings = api.getBookings(_phone);
  await tester.pump(const Duration(seconds: 2)); // lets its timer fire
  final count = (await bookings).length;
  api.failureRate = failureRate;
  return count;
}

void main() {
  testWidgets('tapping Book twice creates one booking', (tester) async {
    final api = slowApi();
    await openFilledForm(tester, api);

    await tapBook(tester);
    await tester.pump(const Duration(milliseconds: 100));
    await tapBook(tester); // the first request is still slow
    await tester.pumpAndSettle();

    expect(await bookingsOnServer(tester, api), 1);
    expect(find.text('9 of 40 seats left'), findsOneWidget);
  });

  testWidgets('two taps in the same frame create one booking', (tester) async {
    final api = slowApi();
    await openFilledForm(tester, api);
    await tester.ensureVisible(_bookButton);

    await tester.tap(_bookButton);
    await tester.tap(_bookButton); // no frame has run in between
    await tester.pumpAndSettle();

    expect(await bookingsOnServer(tester, api), 1);
    expect(find.text('9 of 40 seats left'), findsOneWidget);
  });

  testWidgets('the form is locked while the booking is being sent', (
    tester,
  ) async {
    await openFilledForm(tester, slowApi());

    await tapBook(tester);
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.widget<FilledButton>(_bookButton).onPressed, isNull);
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.add))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextField>(find.widgetWithText(TextField, 'Pilgrim name'))
          .readOnly,
      isTrue,
    );

    await tester.pumpAndSettle();
  });

  testWidgets('after a failed booking the form keeps its values and a retry '
      'succeeds', (tester) async {
    final api = instantApi();
    await openFilledForm(tester, api);
    await tester.tap(find.byTooltip('Add a seat')); // 2 seats
    await tester.pump();

    api
      ..failureRate = 1
      ..lostResponseRate = 0; // the request never arrived
    await tapBook(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('Network problem'), findsOneWidget);
    expect(find.text('Ravi Kumar'), findsOneWidget);
    expect(find.text(_phone), findsOneWidget);
    expect(find.text('Book 2 seats'), findsOneWidget);
    expect(tester.widget<FilledButton>(_bookButton).onPressed, isNotNull);
    expect(await bookingsOnServer(tester, api), 0);

    api.failureRate = 0;
    await tapBook(tester);
    await tester.pumpAndSettle();

    expect(await bookingsOnServer(tester, api), 1);
    expect(find.text('8 of 40 seats left'), findsOneWidget);
  });

  testWidgets('a retry after a lost reply does not book a second time', (
    tester,
  ) async {
    final api = instantApi();
    await openFilledForm(tester, api);

    api
      ..failureRate = 1
      ..lostResponseRate = 1; // the seats were taken, the reply was lost
    await tapBook(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('Network problem'), findsOneWidget);
    expect(
      await bookingsOnServer(tester, api),
      1,
      reason: 'the server did book it',
    );

    api.failureRate = 0;
    await tapBook(tester); // the pilgrim tries again
    await tester.pumpAndSettle();

    expect(await bookingsOnServer(tester, api), 1);
    expect(find.text('Pilgrim shuttle buses'), findsOneWidget);
    expect(find.text('9 of 40 seats left'), findsOneWidget);
    expect(find.textContaining('Booked 1 seat'), findsOneWidget);
  });

  testWidgets('changing the seats after a lost reply does not book twice '
      'without asking', (tester) async {
    final api = instantApi();
    await openFilledForm(tester, api);

    api
      ..failureRate = 1
      ..lostResponseRate = 1;
    await tapBook(tester);
    await tester.pumpAndSettle();

    api.failureRate = 0;
    await tester.tap(find.byTooltip('Add a seat')); // changes their mind
    await tester.pump();
    await tapBook(tester);
    await tester.pumpAndSettle();

    expect(await bookingsOnServer(tester, api), 1);
    expect(
      find.textContaining('earlier booking on this bus went through'),
      findsOneWidget,
    );

    await tapBook(tester); // they really do want another booking
    await tester.pumpAndSettle();

    expect(await bookingsOnServer(tester, api), 2);
  });

  testWidgets('leaving the form after a lost reply and booking again does '
      'not book twice', (tester) async {
    final api = instantApi();
    await openFilledForm(tester, api);

    api
      ..failureRate = 1
      ..lostResponseRate = 1;
    await tapBook(tester);
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    api.failureRate = 0;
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
    await tapBook(tester);
    await tester.pumpAndSettle();

    expect(await bookingsOnServer(tester, api), 1);
    expect(find.textContaining('Booked 1 seat'), findsOneWidget);
  });
}
