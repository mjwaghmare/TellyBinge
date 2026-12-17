import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/utils/upcoming_groups.dart';

void main() {
  // A Thursday, late in the evening: the time of day must not matter.
  final now = DateTime(2026, 12, 17, 23, 30);

  List<String> group(List<String?> dates, {DateTime? at}) => [
    for (final g in groupUpcoming<String?>(
      dates,
      dateOf: (d) => d == null ? null : DateTime.tryParse(d),
      now: at ?? now,
    ))
      '${g.title}: ${[for (final d in g.items) d ?? '-'].join(' ')}',
  ];

  test('tomorrow, then days up to six away, then months, then no date', () {
    expect(
      group([
        null,
        '2027-03-01',
        '2026-12-24',
        '2026-12-23',
        '2027-01-02',
        '2026-12-18',
        '2026-12-19',
        '2026-12-31',
      ]),
      [
        'Tomorrow · Fri 18 Dec: 2026-12-18',
        'Saturday, 19 Dec: 2026-12-19',
        'Wednesday, 23 Dec: 2026-12-23',
        'Later in December: 2026-12-24 2026-12-31',
        'January 2027: 2027-01-02',
        'March 2027: 2027-03-01',
        'Date not announced: -',
      ],
    );
  });

  test('today and earlier are left out', () {
    expect(group(['2026-12-17', '2026-12-01']), isEmpty);
  });

  test('"Later in" follows the month the day headings end in', () {
    expect(group(['2027-01-04', '2027-01-20'], at: DateTime(2026, 12, 29)), [
      'Monday, 4 Jan: 2027-01-04',
      'Later in January: 2027-01-20',
    ]);
  });

  test('the same month in another year gets its own heading', () {
    expect(group(['2026-12-30', '2027-12-30']), [
      'Later in December: 2026-12-30',
      'December 2027: 2027-12-30',
    ]);
  });

  test('days are counted by date, not by hours', () {
    expect(
      calendarDaysBetween(DateTime(2026, 3, 28, 23), DateTime(2026, 3, 30, 1)),
      2,
    );
  });
}
