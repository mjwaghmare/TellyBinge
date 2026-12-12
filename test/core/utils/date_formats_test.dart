import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/utils/date_formats.dart';

void main() {
  final d = DateTime(2017, 12, 1);

  test('one style per role: day-first, no leading zero, no all-caps', () {
    expect(DateFormats.full(d), '1 Dec 2017');
    expect(DateFormats.dayMonth(d), '1 Dec');
    expect(DateFormats.monthYear(d), 'Dec 2017');
    expect(DateFormats.monthTitle(d), 'December 2017');
    expect(DateFormats.spoken(d), '1 December 2017');
  });

  test('API strings parse; bad or missing input uses the fallback', () {
    expect(DateFormats.fullOf('2026-07-19'), '19 Jul 2026');
    expect(DateFormats.monthYearOf('2026-05-01'), 'May 2026');
    expect(DateFormats.fullOf(null, fallback: 'TBA'), 'TBA');
    expect(DateFormats.fullOf('', fallback: 'TBA'), 'TBA');
    expect(DateFormats.fullOf('soon', fallback: 'soon'), 'soon');
  });

  test('upcoming dates carry the weekday', () {
    final fri = DateTime(2026, 12, 18);
    expect(DateFormats.weekdayDayMonth(fri), 'Fri 18 Dec');
    expect(DateFormats.weekdayTitle(fri), 'Friday, 18 Dec');
  });
}
