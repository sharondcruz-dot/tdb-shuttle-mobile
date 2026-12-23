/// Source of the current time.
///
/// Injected everywhere "now" matters (departed trips, today's date) so tests
/// can freeze time instead of depending on when they run.
class Clock {
  const Clock([this._now = _systemNow]);

  final DateTime Function() _now;

  DateTime now() => _now();
}

DateTime _systemNow() => DateTime.now();
