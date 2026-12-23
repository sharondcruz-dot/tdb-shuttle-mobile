import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/api/models.dart';
import 'package:tdb_shuttle_mobile/app.dart';
import 'package:tdb_shuttle_mobile/state/language.dart';
import 'package:tdb_shuttle_mobile/state/selection_store.dart';
import 'package:tdb_shuttle_mobile/util/clock.dart';

// 23 Dec 2026, 09:00 IST. The 10:00 AM Nilakkal bus has 10 of 40 seats left.
final clock = Clock(() => DateTime.utc(2026, 12, 23, 3, 30));

const _tenAm = 'NLK-PMB-20261223-1000';

MockShuttleApi instantApi() => MockShuttleApi(
  failureRate: 0,
  minDelay: Duration.zero,
  maxDelay: Duration.zero,
  clock: clock,
);

/// A tall phone, so the whole trip list is built and the screen reader can
/// reach every row without scrolling.
void tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4200);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

Future<void> pumpApp(
  WidgetTester tester,
  MockShuttleApi api, {
  String? language,
}) async {
  await tester.pumpWidget(
    ShuttleApp(
      api: api,
      clock: clock,
      selectionStore: MemorySelectionStore(),
      languageStore: MemoryLanguageStore(language),
    ),
  );
  await tester.pumpAndSettle();
}

/// Taps a control the way TalkBack's double tap does: through its
/// semantics node, found by what the screen reader reads out.
Future<void> activate(WidgetTester tester, Pattern label) async {
  tester.semantics.tap(find.semantics.byLabel(label));
  await tester.pumpAndSettle();
}

Future<void> meetsAllGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

/// Double-taps a text field to focus it, then types, as TalkBack users do.
Future<void> typeInto(WidgetTester tester, String label, String text) async {
  await activate(tester, label);
  tester.semantics.setText(find.semantics.byLabel(label), text);
  await tester.pumpAndSettle();
}

String? focusedTrip() => FocusManager.instance.primaryFocus?.debugLabel;

void main() {
  testWidgets('a screen reader user books a bus, hears the result and is '
      'left on the bus they booked', (tester) async {
    final semantics = tester.ensureSemantics();
    tallScreen(tester);
    final api = instantApi();
    await pumpApp(tester, api);

    await activate(tester, 'Nilakkal – Pamba');
    await activate(tester, RegExp(r'^10:00 AM IST\n10 of 40 seats left'));

    await typeInto(tester, 'Pilgrim name', 'Ravi Kumar');
    await typeInto(tester, 'Phone number', '9876543210');
    await tester.pumpAndSettle();
    // Swipe up on "Seats" to add one.
    tester.semantics.increase(find.semantics.byLabel('Seats'));
    await tester.pumpAndSettle();
    expect(tester.semantics.find(find.byType(Semantics).first), isNotNull);
    await activate(tester, 'Book 2 seats');

    // The result is a live region, so it is read out without searching.
    expect(
      tester.getSemantics(find.text('Booked 2 seats. Booking ID TDB00001.')),
      isSemantics(
        label: 'Booked 2 seats. Booking ID TDB00001.',
        isLiveRegion: true,
      ),
    );
    // Focus is on the bus just booked, which now shows the seats left.
    expect(focusedTrip(), _tenAm);
    expect(
      find.semantics.byLabel(RegExp(r'^10:00 AM IST\n8 of 40 seats left')),
      findsOne,
    );
    semantics.dispose();
  });

  testWidgets('a failed booking is read out, and the form keeps its values', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tallScreen(tester);
    final api = instantApi();
    await pumpApp(tester, api);
    await activate(tester, 'Nilakkal – Pamba');
    await activate(tester, RegExp(r'^10:00 AM IST'));
    await typeInto(tester, 'Pilgrim name', 'Ravi Kumar');
    await typeInto(tester, 'Phone number', '9876543210');
    await tester.pumpAndSettle();

    api
      ..failureRate = 1
      ..lostResponseRate = 0;
    await activate(tester, 'Book 1 seat');

    const message = 'Network problem. Check your connection and try again.';
    expect(
      tester.getSemantics(find.text(message)),
      isSemantics(label: message, isLiveRegion: true),
    );
    expect(find.text('Ravi Kumar'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('every form field has a label the screen reader reads out', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tallScreen(tester);
    await pumpApp(tester, instantApi());
    await activate(tester, 'Nilakkal – Pamba');
    await activate(tester, RegExp(r'^10:00 AM IST'));

    expect(
      tester.getSemantics(find.byType(TextField).at(0)),
      isSemantics(label: 'Pilgrim name', isTextField: true),
    );
    expect(
      tester.getSemantics(find.byType(TextField).at(1)),
      isSemantics(label: 'Phone number', isTextField: true),
    );
    expect(
      find.semantics.byLabel('Seats'),
      findsOne,
      reason: 'the seat count is one adjustable control',
    );
    expect(
      tester.getSemantics(find.text('Seats')),
      isSemantics(
        label: 'Seats',
        value: '1',
        increasedValue: '2',
        hasIncreaseAction: true,
      ),
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    tester.semantics.tap(
      find.semantics.byPredicate((node) => node.tooltip == 'My bookings'),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byType(TextField)),
      isSemantics(label: 'Phone number', isTextField: true),
    );
    semantics.dispose();
  });

  testWidgets('dates are read out in full, in the chosen language', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, instantApi());

    expect(find.semantics.byLabel('Today, Wednesday 23 December'), findsOne);
    expect(find.semantics.byLabel('Friday 25 December'), findsOne);
    semantics.dispose();
  });

  testWidgets('Malayalam labels reach the screen reader too', (tester) async {
    final semantics = tester.ensureSemantics();
    tallScreen(tester);
    await pumpApp(tester, instantApi(), language: 'ml');
    await activate(tester, 'Nilakkal – Pamba');
    await activate(tester, RegExp(r'^10:00 AM IST'));

    expect(
      tester.getSemantics(find.byType(TextField).at(0)),
      isSemantics(label: 'തീർത്ഥാടകന്റെ പേര്', isTextField: true),
    );
    expect(find.semantics.byLabel('സീറ്റുകൾ'), findsOne);
    expect(find.semantics.byLabel('1 സീറ്റ് ബുക്ക് ചെയ്യുക'), findsOne);
    semantics.dispose();
  });

  group('touch targets of at least 48 dp, labelled, readable contrast', () {
    for (final language in ['en', 'ml']) {
      testWidgets('trip list ($language)', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpApp(tester, instantApi(), language: language);
        await tester.tap(find.text('Nilakkal – Pamba'));
        await tester.pumpAndSettle();
        await meetsAllGuidelines(tester);
        semantics.dispose();
      });

      testWidgets('booking form ($language)', (tester) async {
        final semantics = tester.ensureSemantics();
        tallScreen(tester);
        await pumpApp(tester, instantApi(), language: language);
        await tester.tap(find.text('Nilakkal – Pamba'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('10:00 AM'));
        await tester.pumpAndSettle();
        await meetsAllGuidelines(tester);
        semantics.dispose();
      });

      testWidgets('my bookings ($language)', (tester) async {
        final semantics = tester.ensureSemantics();
        final api = instantApi();
        final booked = api.createBooking(
          const BookingRequest(
            tripId: _tenAm,
            name: 'Ravi Kumar',
            phone: '9876543210',
            seats: 2,
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        await booked;
        await pumpApp(tester, api, language: language);
        await tester.tap(find.byIcon(Icons.confirmation_number_outlined));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), '9876543210');
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        await meetsAllGuidelines(tester);
        semantics.dispose();
      });
    }
  });
}
