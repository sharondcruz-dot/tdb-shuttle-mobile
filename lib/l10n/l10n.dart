import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../util/ist.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

/// The interface text and date formats of the language the app is shown in.
extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// For date formatting, e.g. `ml` for Malayalam day and month names.
  String get _localeTag => Localizations.localeOf(this).toLanguageTag();

  /// A departure time in IST, e.g. `10:00 AM`.
  String istTime(DateTime instant) => formatIstTime(instant, _localeTag);

  /// A calendar date, e.g. `Wed 23 Dec` or `ബുധൻ 23 ഡിസം`.
  String day(DateTime date) => formatDay(date, _localeTag);

  /// A calendar date spelled out for screen readers, e.g.
  /// `Friday 25 December`.
  String fullDay(DateTime date) =>
      DateFormat('EEEE d MMMM', _localeTag).format(date);

  /// A bus's departure, e.g. `Wed 23 Dec, 10:00 AM IST`.
  String departure(DateTime instant) =>
      l10n.tripWhen(day(istDateOf(instant)), istTime(instant));
}
