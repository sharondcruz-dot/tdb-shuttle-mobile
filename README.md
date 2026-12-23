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

## Pull requests

Each problem is delivered as its own branch and pull request.

| Problem | Pull request |
|---|---|
| P1 – Trip list and booking form | [#1](https://github.com/sharondcruz-dot/tdb-shuttle-mobile/pull/1) |
| P2 – Deep links and state restoration | [#2](https://github.com/sharondcruz-dot/tdb-shuttle-mobile/pull/2) |
| P3 – Safe submit | [#3](https://github.com/sharondcruz-dot/tdb-shuttle-mobile/pull/3), review fix in [#4](https://github.com/sharondcruz-dot/tdb-shuttle-mobile/pull/4) |
| P4 – My bookings and cancellation | _to be added_ |
| P5 – Accessibility and Malayalam | _to be added_ |
