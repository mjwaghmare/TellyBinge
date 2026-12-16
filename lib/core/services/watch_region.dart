import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import '../constants/watch_countries.dart';

/// The country whose streaming services to show.
///
/// Taken from the phone's time zone, not its language: a phone set to
/// "English (UK)" in India has the locale `en_GB`, which used to show British
/// services. The locale is only a fallback.
class WatchRegion {
  WatchRegion._();

  static String? _timeZone;

  /// Reads the time zone once at startup.
  static Future<void> initialize() async {
    try {
      _timeZone = (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (e) {
      debugPrint('WatchRegion: no time zone, using the locale: $e');
    }
  }

  @visibleForTesting
  static void setTimeZoneForTest(String? timeZone) => _timeZone = timeZone;

  /// Two-letter country code, or null when neither source gives one.
  static String? get country => resolve(
    timeZone: _timeZone,
    localeCountry: PlatformDispatcher.instance.locale.countryCode,
  );

  static String? resolve({String? timeZone, String? localeCountry}) {
    final fromZone = timeZone == null ? null : _countryByZone[timeZone];
    if (fromZone != null) return fromZone;
    final locale = localeCountry?.toUpperCase();
    return locale == null || locale.isEmpty ? null : locale;
  }

  /// Name for use in a sentence ("India", "the United States"), or the code
  /// itself for a country we have no name for.
  static String nameOf(String code) => kWatchCountryNames[code] ?? code;

  static final Map<String, String> _countryByZone = {
    for (final MapEntry(key: country, value: zones)
        in kCountryTimeZones.entries)
      for (final zone in zones.split(' ')) zone: country,
  };
}
