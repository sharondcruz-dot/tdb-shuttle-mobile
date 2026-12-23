import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/navigation/trips_link.dart';

TripsLink? parse(String link) => TripsLink.tryParse(Uri.parse(link));

void main() {
  test('reads the custom-scheme link the OS hands to the app', () {
    final link = parse('tdbshuttle://trips?route=NLK-PMB&date=2026-12-27')!;

    expect(link.routeId, 'NLK-PMB');
    expect(link.date, DateTime.utc(2026, 12, 27));
    expect(link.hasDate, isTrue);
  });

  test('reads the in-app path form', () {
    final link = parse('/trips?route=ERU-PMB&date=2026-12-24')!;

    expect(link.routeId, 'ERU-PMB');
    expect(link.date, DateTime.utc(2026, 12, 24));
  });

  test('accepts a lower-case route code', () {
    expect(parse('tdbshuttle://trips?route=nlk-pmb')!.routeId, 'NLK-PMB');
  });

  test('either parameter can be left out', () {
    final routeOnly = parse('tdbshuttle://trips?route=NLK-PMB')!;
    expect(routeOnly.hasDate, isFalse);
    expect(routeOnly.date, isNull);

    final dateOnly = parse('tdbshuttle://trips?date=2026-12-27')!;
    expect(dateOnly.routeId, isNull);

    expect(parse('tdbshuttle://trips')!.isEmpty, isTrue);
  });

  test('a malformed or impossible date is reported, not guessed', () {
    for (final date in ['27-12-2026', '2026-12-32', '2026-02-30', 'saturday']) {
      final link = parse('tdbshuttle://trips?route=NLK-PMB&date=$date')!;
      expect(link.date, isNull, reason: date);
      expect(link.hasDate, isTrue, reason: date);
    }
  });

  test('badly encoded parameters are ignored instead of throwing', () {
    for (final link in [
      'tdbshuttle://trips?route=%FF',
      'tdbshuttle://trips?route=%E0%A4&date=2026-12-27',
    ]) {
      expect(parse(link)!.isEmpty, isTrue, reason: link);
    }
  });

  test('other links are not trips links', () {
    expect(parse('tdbshuttle://bookings?phone=9876543210'), isNull);
    expect(parse('https://example.com/trips?route=NLK-PMB'), isNull);
    expect(parse('/'), isNull);
  });

  test('a built link reads back the same', () {
    final uri = TripsLink.build(
      routeId: 'PTA-PMB',
      date: DateTime.utc(2026, 12, 25),
    );

    expect(uri.toString(), 'tdbshuttle://trips?route=PTA-PMB&date=2026-12-25');
    final link = TripsLink.tryParse(uri)!;
    expect(link.routeId, 'PTA-PMB');
    expect(link.date, DateTime.utc(2026, 12, 25));
  });
}
