import 'package:intl/intl.dart';

/// India Standard Time is UTC+05:30 all year (India has no daylight saving),
/// so a fixed offset is exact and no time zone database is needed.
const Duration istOffset = Duration(hours: 5, minutes: 30);

/// Returns a UTC [DateTime] whose fields read as the IST wall-clock time of
/// [instant]. Only use the result for display or calendar maths.
DateTime toIstWallClock(DateTime instant) => instant.toUtc().add(istOffset);

/// The IST calendar date of [instant], as a UTC midnight value.
DateTime istDateOf(DateTime instant) {
  final ist = toIstWallClock(instant);
  return DateTime.utc(ist.year, ist.month, ist.day);
}

/// Converts an IST wall-clock time on [day] to the real instant, in UTC.
DateTime istToUtc(DateTime day, int hour, int minute) =>
    DateTime.utc(day.year, day.month, day.day, hour, minute).subtract(istOffset);

/// Departure time in IST, for example `10:00 AM`, whatever the device zone.
/// [locale] picks the language, e.g. `ml`; null means the default locale.
String formatIstTime(DateTime instant, [String? locale]) =>
    DateFormat('h:mm a', locale).format(toIstWallClock(instant));

/// A calendar date such as `Thu 24 Dec`, in [locale]'s day and month names.
String formatDay(DateTime date, [String? locale]) =>
    DateFormat('EEE d MMM', locale).format(date);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// A calendar date as `2026-12-27`, the form used in links and storage.
String formatIsoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

final RegExp _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Parses `2026-12-27` into a UTC midnight date. Returns null for anything
/// else, including dates that do not exist such as `2026-02-30`.
DateTime? parseIsoDate(String? text) {
  final match = _isoDate.firstMatch(text?.trim() ?? '');
  if (match == null) return null;
  final [year, month, day] = [
    for (var i = 1; i <= 3; i++) int.parse(match.group(i)!),
  ];
  final date = DateTime.utc(year, month, day);
  // DateTime rolls 30 Feb over to 2 Mar; reject instead of guessing.
  return date.month == month && date.day == day ? date : null;
}
