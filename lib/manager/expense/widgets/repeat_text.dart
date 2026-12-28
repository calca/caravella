import 'package:caravella_core/caravella_core.dart';
import 'package:intl/intl.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;

/// How an expense that repeats (#602) is said.
abstract final class RepeatText {
  /// "Every month".
  static String every(gen.AppLocalizations gloc, RepeatEvery every) =>
      switch (every) {
        RepeatEvery.week => gloc.repeat_every_week,
        RepeatEvery.month => gloc.repeat_every_month,
        RepeatEvery.year => gloc.repeat_every_year,
      };

  /// "Every month, on day 1", from the first one's date.
  static String everyOn(
    gen.AppLocalizations gloc,
    RepeatEvery every,
    DateTime start,
  ) => switch (every) {
    RepeatEvery.week => gloc.repeat_every_week_on(
      DateFormat.EEEE(gloc.localeName).format(start),
    ),
    RepeatEvery.month => gloc.repeat_every_month_on(start.day),
    RepeatEvery.year => gloc.repeat_every_year_on(
      DateFormat.MMMMd(gloc.localeName).format(start),
    ),
  };

  /// "1 February", with the year only when it could be mistaken for the
  /// one near [now].
  static String day(gen.AppLocalizations gloc, DateTime day, {DateTime? now}) =>
      (day.difference(now ?? DateTime.now()).inDays.abs() < 300
              ? DateFormat.MMMMd(gloc.localeName)
              : DateFormat.yMMMMd(gloc.localeName))
          .format(day);
}
