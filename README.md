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

## Pull requests

Each problem is delivered as its own branch and pull request.

| Problem | Pull request |
|---|---|
| P1 – Trip list and booking form | _to be added_ |
| P2 – Deep links and state restoration | _to be added_ |
| P3 – Safe submit | _to be added_ |
| P4 – My bookings and cancellation | _to be added_ |
| P5 – Accessibility and Malayalam | _to be added_ |
