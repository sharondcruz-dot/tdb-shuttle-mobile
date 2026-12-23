# TDB Shuttle (mobile)

A pilgrim shuttle-bus seat booking app for the Travancore Devaswom Board.
During the festival season the board runs shuttle buses between the base camps
and the temple; pilgrims pick a route and date, see the day's trips, and book seats.

There is no real backend: the app talks to an in-memory mock API
(`lib/api/`) that behaves like an unreliable network (random 200–1500 ms delay,
20% failure rate by default).

## Stack

- Flutter 3.x (stable), Dart 3 with sound null safety
- Target: Android (iOS is a bonus)
- Tests: `flutter_test` (unit and widget tests)

## Run the app

```sh
flutter pub get
flutter run
```

## Run the checks

```sh
flutter analyze
flutter test
```

## Deep links

A shared link opens the app on a route and date:

```
tdbshuttle://trips?route=NLK-PMB&date=2026-12-27
```

- `route`: `NLK-PMB` (Nilakkal – Pamba), `ERU-PMB` (Erumeli – Pamba) or
  `PTA-PMB` (Pathanamthitta – Pamba). Either parameter can be left out.
- `date`: `YYYY-MM-DD`, read as an IST date. Buses are sold for today and the
  next 6 days; a link to any other date opens today and says so.

Pick a date in that window when you test. With the app installed on a running
emulator or simulator:

```sh
# Android emulator (works in bash, zsh and PowerShell)
adb shell am start -W -a android.intent.action.VIEW -d "'tdbshuttle://trips?route=NLK-PMB&date=2026-12-27'" in.tdb.tdb_shuttle_mobile

# iOS simulator
xcrun simctl openurl booted "tdbshuttle://trips?route=NLK-PMB&date=2026-12-27"
```

The inner single quotes matter on Android: `adb shell` runs the command in the
device's shell, where an unquoted `&` would cut the link off after the route.
Try it both with the app closed (cold start) and with it open in the
background.

## Language

The translate button (文A) in the trip list's app bar switches between English and
Malayalam (മലയാളം). Labels, buttons, messages, and day and month names follow the
choice, and the app remembers it. Until a choice is made, the app follows the
phone's language: Malayalam on a Malayalam phone, English otherwise. Route and
pilgrim names come from the server and are not translated.

Translations are in `lib/l10n/app_en.arb` and `lib/l10n/app_ml.arb`. After
editing them, run `flutter gen-l10n` (or any `flutter run`/`flutter test`) and
commit the regenerated `app_localizations*.dart` files.

## Accessibility

- Every control in the booking flow has a label and at least a 48 dp touch
  target (checked by `test/accessibility_test.dart` against Flutter's Android
  and iOS guidelines).
- Booking results are announced: the confirmation and errors are live regions,
  so TalkBack reads them without the user looking for them. After a booking,
  focus (keyboard and screen reader) moves to the bus that was booked. With a
  screen reader on, the app first lets TalkBack announce the trip list, then
  moves its focus to the bus, then shows the confirmation, so neither cuts the
  other off.
- Seats is one adjustable control: in TalkBack, swipe up or down to change it.
- Text stays readable at 200% (Android's largest font size). App bar titles
  and labels wrap instead of being cut off (`test/large_text_test.dart`).

TalkBack walkthrough (Android emulator, Settings › Accessibility › TalkBack):
swipe right to the route, double-tap; swipe to a date chip (read as e.g.
"Tomorrow, Thursday 24 December"), double-tap; swipe to a bus ("10:00 AM IST,
8 of 40 seats left"), double-tap; double-tap "Pilgrim name" and type, then
"Phone number"; on "Seats" swipe up to add a seat; double-tap "Book 2 seats".
Back on the trip list, TalkBack's focus moves to the bus you booked ("10:00 AM
IST, 6 of 40 seats left"), then it reads "Booked 2 seats. Booking ID …".

## Pull requests

Each problem is delivered as its own branch and pull request.

| Problem | Pull request |
|---|---|
| P1 – Trip list and booking form | [#1](https://github.com/sharondcruz-dot/tdb-shuttle-mobile/pull/1) |
| P2 – Deep links and state restoration | [#2](https://github.com/sharondcruz-dot/tdb-shuttle-mobile/pull/2) |
| P3 – Safe submit | [#3](https://github.com/sharondcruz-dot/tdb-shuttle-mobile/pull/3), review fix in [#4](https://github.com/sharondcruz-dot/tdb-shuttle-mobile/pull/4) |
| P4 – My bookings and cancellation | [#5](https://github.com/sharondcruz-dot/tdb-shuttle-mobile/pull/5) |
| P5 – Accessibility and Malayalam | [#6](https://github.com/sharondcruz-dot/tdb-shuttle-mobile/pull/6) |
