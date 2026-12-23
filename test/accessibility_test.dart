import 'dart:ui' show LocaleStringAttribute;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/api/models.dart';
import 'package:tdb_shuttle_mobile/app.dart';
import 'package:tdb_shuttle_mobile/state/language.dart';
import 'package:tdb_shuttle_mobile/state/selection_store.dart';
import 'package:tdb_shuttle_mobile/ui/trips_screen.dart';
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

/// The semantics nodes the app asked the screen reader to move its focus
/// to, in order.
List<int> screenReaderFocusRequests(WidgetTester tester) {
  final nodeIds = <int>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
    SystemChannels.accessibility,
    (message) async {
      final event = message as Map<Object?, Object?>;
      if (event['type'] == 'focus') nodeIds.add(event['nodeId']! as int);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockDecodedMessageHandler<dynamic>(
          SystemChannels.accessibility,
          null,
        ),
  );
  return nodeIds;
}

/// Turns on what TalkBack and VoiceOver turn on: accessible navigation.
void screenReaderOn(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(accessibleNavigation: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Fills in the open booking form and books, as a screen reader user does.
Future<void> bookWithScreenReader(
  WidgetTester tester, {
  required int seats,
}) async {
  await typeInto(tester, 'Pilgrim name', 'Ravi Kumar');
  await typeInto(tester, 'Phone number', '9876543210');
  for (var i = 1; i < seats; i++) {
    // Swipe up on "Seats" to add one.
    tester.semantics.increase(find.semantics.byLabel('Seats'));
    await tester.pumpAndSettle();
  }
  await activate(tester, seats == 1 ? 'Book 1 seat' : 'Book $seats seats');
}

SemanticsFinder bookedMessage(String text) => find.semantics.byPredicate(
  (node) => node.label == text && node.flagsCollection.isLiveRegion,
);

void main() {
  testWidgets('a screen reader user books a bus, is left on the bus they '
      'booked, then hears the result', (tester) async {
    final semantics = tester.ensureSemantics();
    screenReaderOn(tester);
    final focusRequests = screenReaderFocusRequests(tester);
    tallScreen(tester);
    final api = instantApi();
    await pumpApp(tester, api);

    await activate(tester, 'Nilakkal – Pamba');
    await activate(tester, RegExp(r'^10:00 AM IST\n10 of 40 seats left'));
    await bookWithScreenReader(tester, seats: 2);

    // Back on the trip list. Keyboard focus is on the bus just booked, which
    // now shows the seats left. The screen reader is announcing the screen,
    // so its focus and the result wait, or they would be cut off.
    final bookedRow = find.semantics.byLabel(
      RegExp(r'^10:00 AM IST\n8 of 40 seats left'),
    );
    expect(bookedRow, findsOne);
    expect(focusedTrip(), _tenAm);
    expect(focusRequests, isEmpty);
    expect(find.textContaining('Booked'), findsNothing);

    // Then the screen reader's focus moves to the bus, and the result, a
    // live region, is read out after it.
    await tester.pump(TripsScreen.screenReaderSettleTime);
    expect(focusRequests, [bookedRow.evaluate().single.id]);
    expect(find.textContaining('Booked'), findsNothing);
    await tester.pump(TripsScreen.resultAfterFocusTime);
    await tester.pumpAndSettle();
    expect(bookedMessage('Booked 2 seats. Booking ID TDB00001.'), findsOne);
    semantics.dispose();
  });

  testWidgets('a second booking reads out its own result, not the first', (
    tester,
  ) async {
    // With a screen reader on, a snackbar with an action stays until it is
    // dismissed, so the first booking's message is still up.
    final semantics = tester.ensureSemantics();
    screenReaderOn(tester);
    tallScreen(tester);
    await pumpApp(tester, instantApi());
    await activate(tester, 'Nilakkal – Pamba');

    await activate(tester, RegExp(r'^10:00 AM IST\n10 of 40 seats left'));
    await bookWithScreenReader(tester, seats: 1);
    await tester.pump(TripsScreen.screenReaderSettleTime);
    await tester.pump(TripsScreen.resultAfterFocusTime);
    await tester.pumpAndSettle();
    expect(bookedMessage('Booked 1 seat. Booking ID TDB00001.'), findsOne);

    await activate(tester, RegExp(r'^10:00 AM IST\n9 of 40 seats left'));
    await bookWithScreenReader(tester, seats: 1);
    await tester.pump(TripsScreen.screenReaderSettleTime);
    await tester.pump(TripsScreen.resultAfterFocusTime);
    await tester.pumpAndSettle();
    expect(bookedMessage('Booked 1 seat. Booking ID TDB00002.'), findsOne);
    expect(find.textContaining('TDB00001'), findsNothing);
    semantics.dispose();
  });

  testWidgets('without a screen reader, the result shows at once', (
    tester,
  ) async {
    tallScreen(tester);
    await pumpApp(tester, instantApi());
    await tester.tap(find.text('Nilakkal – Pamba'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10:00 AM'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Ravi Kumar');
    await tester.enterText(find.byType(TextFormField).last, '9876543210');
    await tester.tap(find.text('Book 1 seat'));
    await tester.pumpAndSettle();
    expect(find.text('Booked 1 seat. Booking ID TDB00001.'), findsOne);
    expect(focusedTrip(), _tenAm);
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

  testWidgets('each language in the menu is read in its own voice', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, instantApi());
    await tester.tap(find.byTooltip('Language'));
    await tester.pumpAndSettle();

    String? spokenIn(String name) {
      final node = find.semantics.byLabel(name).evaluate().single;
      final attributes = node.attributedLabel.attributes;
      return attributes
          .whereType<LocaleStringAttribute>()
          .singleOrNull
          ?.locale
          .languageCode;
    }

    expect(spokenIn('മലയാളം'), 'ml');
    expect(spokenIn('English'), 'en');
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
