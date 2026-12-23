import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/api_exception.dart';
import 'package:tdb_shuttle_mobile/api/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/api/models.dart';
import 'package:tdb_shuttle_mobile/app.dart';
import 'package:tdb_shuttle_mobile/state/selection_store.dart';
import 'package:tdb_shuttle_mobile/util/clock.dart';

// Wednesday 23 Dec 2026, 09:00 IST. Buses are on sale until Tue 29 Dec.
final clock = Clock(() => DateTime.utc(2026, 12, 23, 3, 30));

MockShuttleApi instantApi() => MockShuttleApi(
  failureRate: 0,
  minDelay: Duration.zero,
  maxDelay: Duration.zero,
  clock: clock,
);

Future<void> pumpApp(
  WidgetTester tester, {
  MockShuttleApi? api,
  SelectionStore? store,
}) async {
  await tester.pumpWidget(
    ShuttleApp(
      api: api ?? instantApi(),
      clock: clock,
      selectionStore: store ?? MemorySelectionStore(),
    ),
  );
  await tester.pumpAndSettle();
}

bool isChipSelected(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

/// Whether the whole of [finder]'s widget is inside the screen.
bool isOnScreen(WidgetTester tester, Finder finder) {
  final screen =
      Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
  final rect = tester.getRect(finder);
  return screen.contains(rect.topLeft) && screen.contains(rect.bottomRight);
}

/// Simulates the OS delivering a link while the app is already running.
Future<void> openLinkWhileRunning(WidgetTester tester, String link) async {
  await tester.binding.handlePushRoute(link);
  await tester.pumpAndSettle();
}

Future<void> openBookingForm(
  WidgetTester tester,
  String route,
  String time,
) async {
  await tester.tap(find.text(route));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text(time),
    100,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.tap(find.text(time));
  await tester.pumpAndSettle();
  expect(find.text('Book seats'), findsOneWidget);
}

/// Brings the route and date chips back on screen; rows scrolled far away
/// are not built.
Future<void> scrollToTop(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('Route'),
    -300,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
}

/// Simulates the Android system back button.
Future<void> pressSystemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a deep link that starts the app shows its route and date', (
    tester,
  ) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue =
        'tdbshuttle://trips?route=NLK-PMB&date=2026-12-27';
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );

    await pumpApp(tester);

    expect(isChipSelected(tester, 'Nilakkal – Pamba'), isTrue);
    expect(isChipSelected(tester, 'Sun 27 Dec'), isTrue);
    // Sunday's buses, none of which has left yet.
    expect(find.text('Departed'), findsNothing);
    expect(find.text('4:00 AM'), findsOneWidget);
  });

  testWidgets('a deep link opened while the app runs replaces the selection, '
      'and back returns to the previous one', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Erumeli – Pamba'));
    await tester.pumpAndSettle();

    await openLinkWhileRunning(
      tester,
      'tdbshuttle://trips?route=NLK-PMB&date=2026-12-27',
    );
    expect(isChipSelected(tester, 'Nilakkal – Pamba'), isTrue);
    expect(isChipSelected(tester, 'Sun 27 Dec'), isTrue);

    await pressSystemBack(tester);
    expect(isChipSelected(tester, 'Erumeli – Pamba'), isTrue);
    expect(isChipSelected(tester, 'Today'), isTrue);
  });

  testWidgets('the same link opened twice is applied both times', (
    tester,
  ) async {
    const link = 'tdbshuttle://trips?route=NLK-PMB&date=2026-12-27';
    await pumpApp(tester);
    await openLinkWhileRunning(tester, link);
    await tester.tap(find.text('Erumeli – Pamba'));
    await tester.pumpAndSettle();

    await openLinkWhileRunning(tester, link);

    expect(isChipSelected(tester, 'Nilakkal – Pamba'), isTrue);
  });

  testWidgets('a link to a date that is not on sale explains what it shows', (
    tester,
  ) async {
    await pumpApp(tester);

    await openLinkWhileRunning(
      tester,
      'tdbshuttle://trips?route=NLK-PMB&date=2026-12-01',
    );

    expect(isChipSelected(tester, 'Today'), isTrue);
    expect(
      find.text("Buses for that date aren't on sale. Showing today's buses."),
      findsOneWidget,
    );
  });

  testWidgets('a linked date off the edge of the date row is scrolled into '
      'view', (tester) async {
    // A narrow phone: only the first few date chips fit.
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    expect(isOnScreen(tester, find.text('Tue 29 Dec')), isFalse);

    await openLinkWhileRunning(
      tester,
      'tdbshuttle://trips?route=NLK-PMB&date=2026-12-29',
    );

    expect(isOnScreen(tester, find.text('Tue 29 Dec')), isTrue);
    expect(isChipSelected(tester, 'Tue 29 Dec'), isTrue);

    await pressSystemBack(tester); // back to today
    expect(isOnScreen(tester, find.text('Today')), isTrue);
  });

  testWidgets(
    'a badly encoded link opens the trips screen, not an error page',
    (tester) async {
      tester.binding.platformDispatcher.defaultRouteNameTestValue =
          'tdbshuttle://trips?route=%FF&date=2026-12-27';
      addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
      );

      await pumpApp(tester);

      expect(find.text('Pilgrim shuttle buses'), findsOneWidget);
      expect(find.text('Choose a route to see the buses.'), findsOneWidget);
    },
  );

  testWidgets('an unknown route linked while routes fail to load gets the '
      'notice once they load, not a dead-end error', (tester) async {
    // As seen on the emulator: the routes call failed but trips calls work.
    final api = RoutesDownApi();
    await pumpApp(tester, api: api);

    await openLinkWhileRunning(
      tester,
      'tdbshuttle://trips?route=XYZ-PMB&date=2026-12-27',
    );
    expect(find.text('Unknown route.'), findsNothing);
    expect(find.text('Retry'), findsOneWidget); // only the routes one

    api.routesDown = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(
      find.text('That route is not available. Choose a route below.'),
      findsOneWidget,
    );
    expect(find.text('Choose a route to see the buses.'), findsOneWidget);
    expect(isChipSelected(tester, 'Sun 27 Dec'), isTrue);
  });

  testWidgets('system back steps back through route and date choices', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Nilakkal – Pamba'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tomorrow'));
    await tester.pumpAndSettle();

    await pressSystemBack(tester);
    expect(isChipSelected(tester, 'Nilakkal – Pamba'), isTrue);
    expect(isChipSelected(tester, 'Today'), isTrue);

    await pressSystemBack(tester);
    expect(isChipSelected(tester, 'Nilakkal – Pamba'), isFalse);
    expect(find.text('Choose a route to see the buses.'), findsOneWidget);
  });

  testWidgets('back on the booking form closes the form, not the selection', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Nilakkal – Pamba'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('10:00 AM'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('10:00 AM'));
    await tester.pumpAndSettle();
    expect(find.text('Book seats'), findsOneWidget);

    await pressSystemBack(tester);

    expect(find.text('Book seats'), findsNothing);
    expect(find.text('10:00 AM'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Nilakkal – Pamba'),
      -100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(isChipSelected(tester, 'Nilakkal – Pamba'), isTrue);
  });

  testWidgets('a link opened over the booking form closes it and shows the '
      "link's route and date", (tester) async {
    await pumpApp(tester);
    await openBookingForm(tester, 'Nilakkal – Pamba', '10:00 AM');

    await openLinkWhileRunning(
      tester,
      'tdbshuttle://trips?route=ERU-PMB&date=2026-12-27',
    );

    expect(find.text('Book seats'), findsNothing);
    await scrollToTop(tester);
    expect(isChipSelected(tester, 'Erumeli – Pamba'), isTrue);
    expect(isChipSelected(tester, 'Sun 27 Dec'), isTrue);
  });

  testWidgets('a link opened while a booking is being sent leaves the form '
      'open, so the booking is not lost', (tester) async {
    final api = MockShuttleApi(
      failureRate: 0,
      minDelay: const Duration(seconds: 1),
      maxDelay: const Duration(seconds: 1),
      clock: clock,
    );
    await pumpApp(tester, api: api);
    await openBookingForm(tester, 'Nilakkal – Pamba', '10:00 AM');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Pilgrim name'),
      'Ravi Kumar',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone number'),
      '9876543210',
    );
    await tester.tap(find.text('Book 1 seat'));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.binding.handlePushRoute(
      'tdbshuttle://trips?route=ERU-PMB&date=2026-12-27',
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Book seats'), findsOneWidget);

    await tester.pumpAndSettle(); // the booking reply arrives
    expect(find.text('Book seats'), findsNothing);
    expect(find.textContaining('Booked 1 seat'), findsOneWidget);
    await scrollToTop(tester);
    expect(isChipSelected(tester, 'Erumeli – Pamba'), isTrue);
  });

  testWidgets('the selection survives the app being closed and reopened', (
    tester,
  ) async {
    final store = MemorySelectionStore();
    await pumpApp(tester, store: store);
    await tester.tap(find.text('Pathanamthitta – Pamba'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Fri 25 Dec'));
    await tester.tap(find.text('Fri 25 Dec'));
    await tester.pumpAndSettle();

    // Kill the app, then start it again against the same storage.
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, store: store);

    expect(isChipSelected(tester, 'Pathanamthitta – Pamba'), isTrue);
    expect(isChipSelected(tester, 'Fri 25 Dec'), isTrue);
    expect(find.text('10:00 AM'), findsOneWidget);
  });

  testWidgets('a slow reply for a date the pilgrim left is never shown', (
    tester,
  ) async {
    final api = SlowFirstReplyApi();
    await pumpApp(tester, api: api);

    // Today's list (3 buses already departed) takes 5 s to arrive;
    // tomorrow's (none departed) comes back at once.
    await tester.tap(find.text('Nilakkal – Pamba'));
    await tester.pump();
    await tester.tap(find.text('Tomorrow'));
    await tester.pumpAndSettle();
    expect(find.text('Departed'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(api.repliesSent, 2, reason: 'the slow reply did arrive');
    expect(isChipSelected(tester, 'Tomorrow'), isTrue);
    expect(find.text('Departed'), findsNothing);
  });
}

/// The first getTrips call takes 5 s; every later one is instant.
class SlowFirstReplyApi extends MockShuttleApi {
  SlowFirstReplyApi()
    : super(
        failureRate: 0,
        minDelay: Duration.zero,
        maxDelay: Duration.zero,
        clock: clock,
      );

  int repliesSent = 0;
  bool _isFirstCall = true;

  @override
  Future<List<Trip>> getTrips(String routeId, DateTime date) async {
    if (_isFirstCall) {
      _isFirstCall = false;
      await Future<void>.delayed(const Duration(seconds: 5));
    }
    final trips = await super.getTrips(routeId, date);
    repliesSent++;
    return trips;
  }
}

/// getRoutes fails while [routesDown] is true; everything else works.
class RoutesDownApi extends MockShuttleApi {
  RoutesDownApi()
    : super(
        failureRate: 0,
        minDelay: Duration.zero,
        maxDelay: Duration.zero,
        clock: clock,
      );

  bool routesDown = true;

  @override
  Future<List<ShuttleRoute>> getRoutes() async {
    if (routesDown) throw const ApiException.network();
    return super.getRoutes();
  }
}
