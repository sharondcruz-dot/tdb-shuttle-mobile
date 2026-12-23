import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/api/models.dart';
import 'package:tdb_shuttle_mobile/app.dart';
import 'package:tdb_shuttle_mobile/state/language.dart';
import 'package:tdb_shuttle_mobile/state/selection_store.dart';
import 'package:tdb_shuttle_mobile/util/clock.dart';

// 23 Dec 2026, 09:00 IST.
final clock = Clock(() => DateTime.utc(2026, 12, 23, 3, 30));

const _tenAm = 'NLK-PMB-20261223-1000';

/// Android's largest font size setting (Settings > Display > Font size).
const largestFontScale = 2.0;

MockShuttleApi instantApi() => MockShuttleApi(
  failureRate: 0,
  minDelay: Duration.zero,
  maxDelay: Duration.zero,
  clock: clock,
);

/// A common small phone, 360 x 800 dp, at the largest font size.
void smallPhoneWithLargestText(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = largestFontScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> pumpApp(
  WidgetTester tester,
  MockShuttleApi api,
  String language,
) async {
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

/// Texts on screen that were cut short (ellipsis, fade or clip) instead of
/// wrapping. Layout overflows fail the test by themselves.
List<String> truncatedTexts(WidgetTester tester) => [
  for (final paragraph in tester.allRenderObjects.whereType<RenderParagraph>())
    if (paragraph.didExceedMaxLines) paragraph.text.toPlainText(),
];

final phoneField = find.byWidgetPredicate(
  (w) => w is TextField && w.keyboardType == TextInputType.phone,
);

final verticalList = find.byWidgetPredicate(
  (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
);

/// Scrolls through the screen's main list, checking each part on the way.
Future<void> checkWholeScreen(WidgetTester tester) async {
  final lists = verticalList;
  expect(truncatedTexts(tester), isEmpty);
  if (lists.evaluate().isEmpty) return;
  for (var i = 0; i < 20; i++) {
    final position = tester.state<ScrollableState>(lists.last).position;
    if (position.pixels >= position.maxScrollExtent) break;
    await tester.drag(lists.last, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(truncatedTexts(tester), isEmpty);
  }
}

void main() {
  for (final language in ['en', 'ml']) {
    group('at the largest font size ($language)', () {
      testWidgets('trip list', (tester) async {
        smallPhoneWithLargestText(tester);
        await pumpApp(tester, instantApi(), language);
        await tester.tap(find.text('Nilakkal – Pamba'));
        await tester.pumpAndSettle();

        await checkWholeScreen(tester);
      });

      testWidgets('booking form, with an error showing', (tester) async {
        smallPhoneWithLargestText(tester);
        final api = instantApi();
        await pumpApp(tester, api, language);
        await tester.tap(find.text('Nilakkal – Pamba'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('10:00 AM'),
          200,
          scrollable: verticalList.first,
        );
        await tester.ensureVisible(find.text('10:00 AM'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('10:00 AM'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).at(0), 'Ravi Kumar');
        await tester.scrollUntilVisible(
          phoneField,
          200,
          scrollable: verticalList.first,
        );
        await tester.enterText(phoneField, '9876543210');
        api
          ..failureRate = 1
          ..lostResponseRate = 0;
        await tester.scrollUntilVisible(
          find.byType(FilledButton),
          200,
          scrollable: verticalList.first,
        );
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();

        await checkWholeScreen(tester);
      });

      testWidgets('my bookings, with the cancel dialog', (tester) async {
        smallPhoneWithLargestText(tester);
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
        await pumpApp(tester, api, language);
        await tester.tap(find.byIcon(Icons.confirmation_number_outlined));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), '9876543210');
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        await checkWholeScreen(tester);

        await tester.ensureVisible(find.byType(OutlinedButton));
        await tester.tap(find.byType(OutlinedButton));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(truncatedTexts(tester), isEmpty);
      });
    });
  }
}
