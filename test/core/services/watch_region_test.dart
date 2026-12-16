import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/constants/watch_countries.dart';
import 'package:popverse/core/services/watch_region.dart';

void main() {
  test('UK English phone in India is in India', () {
    for (final zone in ['Asia/Kolkata', 'Asia/Calcutta']) {
      expect(WatchRegion.resolve(timeZone: zone, localeCountry: 'GB'), 'IN');
    }
  });

  test('falls back to the locale when the time zone says nothing', () {
    for (final zone in [null, 'Etc/UTC', 'GMT']) {
      expect(WatchRegion.resolve(timeZone: zone, localeCountry: 'in'), 'IN');
    }
    expect(WatchRegion.resolve(), isNull);
    expect(WatchRegion.resolve(localeCountry: ''), isNull);
  });

  test('every country with a time zone has a name', () {
    expect(
      kCountryTimeZones.keys.where((c) => !kWatchCountryNames.containsKey(c)),
      isEmpty,
    );
    expect(WatchRegion.nameOf('IN'), 'India');
    expect(WatchRegion.nameOf('ZZ'), 'ZZ');
  });

  test('no time zone belongs to two countries', () {
    final zones = kCountryTimeZones.values.expand((z) => z.split(' ')).toList();
    expect(zones.toSet(), hasLength(zones.length));
  });
}
