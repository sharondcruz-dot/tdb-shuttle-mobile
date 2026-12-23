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
String formatIstTime(DateTime instant) =>
    DateFormat('h:mm a').format(toIstWallClock(instant));

/// A calendar date such as `Thu 24 Dec`.
String formatDay(DateTime date) => DateFormat('EEE d MMM').format(date);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
