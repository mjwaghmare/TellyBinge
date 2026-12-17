import 'package:intl/intl.dart';

/// The app's only date formats. Day-first, short month, no all-caps, no
/// leading zeros, so a date reads the same on every screen:
///
/// | Helper        | Example          | Use for                                  |
/// |---------------|------------------|------------------------------------------|
/// | [full]        | `19 Jul 2026`    | Any specific date (release, air, watched)|
/// | [dayMonth]    | `19 Jul`         | Space-tight spots where the year is obvious |
/// | [monthYear]   | `Jul 2026`       | Poster captions, month-level precision   |
/// | [monthTitle]  | `July 2026`      | Calendar / month headings                |
/// | [monthName]   | `July`          | A month whose year is obvious            |
/// | [spoken]      | `19 July 2026`   | Screen-reader labels (no abbreviations)  |
/// | [weekdayDayMonth] | `Sun 19 Jul` | Upcoming air dates                       |
/// | [weekdayTitle] | `Sunday, 19 Jul` | Day group headings                      |
///
/// Strings from the API (`2026-07-19`) go through the `*Of` variants, which
/// return [fallback] when the string is missing or not a date.
abstract final class DateFormats {
  static final DateFormat _full = DateFormat('d MMM yyyy');
  static final DateFormat _dayMonth = DateFormat('d MMM');
  static final DateFormat _monthYear = DateFormat('MMM yyyy');
  static final DateFormat _monthTitle = DateFormat('MMMM yyyy');
  static final DateFormat _monthName = DateFormat('MMMM');
  static final DateFormat _spoken = DateFormat('d MMMM yyyy');
  static final DateFormat _weekdayDayMonth = DateFormat('EEE d MMM');
  static final DateFormat _weekdayTitle = DateFormat('EEEE, d MMM');

  /// `Fri 12 Dec`: upcoming air dates within the next months.
  static String weekdayDayMonth(DateTime date) => _weekdayDayMonth.format(date);

  /// `Friday, 12 Dec`: day group headings (e.g. Upcoming).
  static String weekdayTitle(DateTime date) => _weekdayTitle.format(date);

  static String full(DateTime date) => _full.format(date);
  static String dayMonth(DateTime date) => _dayMonth.format(date);
  static String monthYear(DateTime date) => _monthYear.format(date);
  static String monthTitle(DateTime date) => _monthTitle.format(date);
  static String monthName(DateTime date) => _monthName.format(date);
  static String spoken(DateTime date) => _spoken.format(date);

  /// Parses an API date string; null when missing or invalid.
  static DateTime? parse(String? value) =>
      (value == null || value.isEmpty) ? null : DateTime.tryParse(value);

  static String fullOf(String? value, {String fallback = ''}) {
    final d = parse(value);
    return d == null ? fallback : full(d);
  }

  static String monthYearOf(String? value, {String fallback = ''}) {
    final d = parse(value);
    return d == null ? fallback : monthYear(d);
  }
}
