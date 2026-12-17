import 'date_formats.dart';

/// Whole calendar days from [from] to [to], ignoring the time of day.
/// Counted in UTC, so a clock change in between can't make it one short.
int calendarDaysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;

/// One heading of an Upcoming tab and the items under it.
typedef UpcomingGroup<T> = ({String title, List<T> items});

/// Splits [items] into the headings both Upcoming tabs use, soonest first:
///
/// 1. `Tomorrow · Fri 18 Dec`
/// 2. a heading per day up to six days away: `Saturday, 19 Dec`
/// 3. a heading per month: `January 2027`. The month the daily headings end
///    in reads `Later in December`, since part of it is already listed above.
/// 4. `Date not announced`, for items without a date
///
/// Anything dated today or earlier is left out: it belongs on the Watchlist.
List<UpcomingGroup<T>> groupUpcoming<T>(
  Iterable<T> items, {
  required DateTime? Function(T item) dateOf,
  required DateTime now,
}) {
  final dated = <({T item, DateTime date, int days, int order})>[];
  final undated = <T>[];
  for (final item in items) {
    final date = dateOf(item);
    if (date == null) {
      undated.add(item);
      continue;
    }
    final days = calendarDaysBetween(now, date);
    if (days < 1) continue;
    dated.add((item: item, date: date, days: days, order: dated.length));
  }
  // Same-day items keep the order they came in.
  dated.sort((a, b) {
    final byDay = a.days.compareTo(b.days);
    return byDay != 0 ? byDay : a.order.compareTo(b.order);
  });

  final lastListedDay = DateTime.utc(now.year, now.month, now.day + 6);
  String titleOf(DateTime date, int days) {
    if (days == 1) return 'Tomorrow · ${DateFormats.weekdayDayMonth(date)}';
    if (days <= 6) return DateFormats.weekdayTitle(date);
    final sameMonth =
        date.year == lastListedDay.year && date.month == lastListedDay.month;
    return sameMonth
        ? 'Later in ${DateFormats.monthName(date)}'
        : DateFormats.monthTitle(date);
  }

  final groups = <UpcomingGroup<T>>[];
  for (final entry in dated) {
    final title = titleOf(entry.date, entry.days);
    if (groups.isEmpty || groups.last.title != title) {
      groups.add((title: title, items: <T>[]));
    }
    groups.last.items.add(entry.item);
  }
  if (undated.isNotEmpty) {
    groups.add((title: 'Date not announced', items: undated));
  }
  return groups;
}
