import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:tdb_shuttle_mobile/api/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/app.dart';
import 'package:tdb_shuttle_mobile/state/language.dart';
import 'package:tdb_shuttle_mobile/state/selection_store.dart';
import 'package:tdb_shuttle_mobile/util/clock.dart';

// 23 Dec 2026, 09:00 IST.
final clock = Clock(() => DateTime.utc(2026, 12, 23, 3, 30));

MockShuttleApi instantApi() => MockShuttleApi(
  failureRate: 0,
  minDelay: Duration.zero,
  maxDelay: Duration.zero,
  clock: clock,
);

Future<void> pumpApp(WidgetTester tester, LanguageStore store) async {
  await tester.pumpWidget(
    ShuttleApp(
      api: instantApi(),
      clock: clock,
      selectionStore: MemorySelectionStore(),
      languageStore: store,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> chooseLanguage(WidgetTester tester, String name) async {
  await tester.tap(find.byIcon(Icons.translate));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('switching to Malayalam changes labels, buttons and dates', (
    tester,
  ) async {
    await pumpApp(tester, MemoryLanguageStore());
    expect(find.text('Pilgrim shuttle buses'), findsOneWidget);
    expect(find.text('Fri 25 Dec'), findsOneWidget);

    await chooseLanguage(tester, 'മലയാളം');

    expect(find.text('തീർത്ഥാടക ഷട്ടിൽ ബസുകൾ'), findsOneWidget);
    expect(find.text('റൂട്ട്'), findsOneWidget);
    expect(find.text('ഇന്ന്'), findsOneWidget); // Today
    expect(find.text('Fri 25 Dec'), findsNothing);
    final friday = DateFormat('EEE d MMM', 'ml').format(DateTime(2026, 12, 25));
    expect(friday, isNot('Fri 25 Dec'));
    expect(find.text(friday), findsOneWidget);

    // The booking form too: field labels and the Book button.
    await tester.tap(find.text('Nilakkal – Pamba'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('10:00 AM'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('40 സീറ്റുകളിൽ 10 എണ്ണം ബാക്കി'), findsOneWidget);
    await tester.tap(find.text('10:00 AM'));
    await tester.pumpAndSettle();

    expect(find.text('തീർത്ഥാടകന്റെ പേര്'), findsOneWidget);
    expect(find.text('ഫോൺ നമ്പർ'), findsOneWidget);
    expect(find.text('1 സീറ്റ് ബുക്ക് ചെയ്യുക'), findsOneWidget);
    final wednesday = DateFormat(
      'EEE d MMM',
      'ml',
    ).format(DateTime(2026, 12, 23));
    expect(find.text('$wednesday, 10:00 AM IST'), findsOneWidget);

    // Validation messages follow the language as well.
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('തീർത്ഥാടകന്റെ പേര് നൽകുക'), findsOneWidget);
  });

  testWidgets('switching back to English restores the English text', (
    tester,
  ) async {
    await pumpApp(tester, MemoryLanguageStore());
    await chooseLanguage(tester, 'മലയാളം');

    await chooseLanguage(tester, 'English');

    expect(find.text('Pilgrim shuttle buses'), findsOneWidget);
    expect(find.text('Fri 25 Dec'), findsOneWidget);
  });

  testWidgets('the chosen language is remembered when the app restarts', (
    tester,
  ) async {
    final store = MemoryLanguageStore();
    await pumpApp(tester, store);
    await chooseLanguage(tester, 'മലയാളം');
    expect(store.saved, 'ml');

    // A fresh app with the same storage, as after the phone kills it.
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, store);

    expect(find.text('തീർത്ഥാടക ഷട്ടിൽ ബസുകൾ'), findsOneWidget);
  });

  testWidgets('a Malayalam phone starts in Malayalam', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('ml', 'IN')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await pumpApp(tester, MemoryLanguageStore());

    expect(find.text('തീർത്ഥാടക ഷട്ടിൽ ബസുകൾ'), findsOneWidget);
  });

  testWidgets('a phone in another language starts in English', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('hi', 'IN')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await pumpApp(tester, MemoryLanguageStore());

    expect(find.text('Pilgrim shuttle buses'), findsOneWidget);
  });
}
