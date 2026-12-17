import '../../../../core/utils/upcoming_groups.dart';

/// The user's saved movies, split into the lists the Movies tab shows.
class MovieSections {
  const MovieSections({
    this.watchNext = const [],
    this.history = const [],
    this.upcoming = const [],
  });

  /// Released and not watched, newest release first.
  final List<Map<String, dynamic>> watchNext;

  /// Watched, most recently watched first. Includes movies without a release
  /// date: a movie that was watched is never "upcoming".
  final List<Map<String, dynamic>> history;

  /// Not released yet, or no release date. Order is left to [groupUpcoming].
  final List<Map<String, dynamic>> upcoming;

  factory MovieSections.from(
    List<Map<String, dynamic>> movies, {
    required DateTime now,
  }) {
    final watchNext = <Map<String, dynamic>>[];
    final history = <Map<String, dynamic>>[];
    final upcoming = <Map<String, dynamic>>[];
    for (final movie in movies) {
      if (movie['isWatched'] == true) {
        history.add(movie);
        continue;
      }
      final date = releaseDateOf(movie);
      final released = date != null && calendarDaysBetween(now, date) <= 0;
      (released ? watchNext : upcoming).add(movie);
    }
    return MovieSections(
      watchNext: _newestFirst(watchNext, releaseDateOf),
      history: _newestFirst(history, watchedDateOf),
      upcoming: upcoming,
    );
  }

  static final Map<String, DateTime?> _dateCache = {};

  static DateTime? releaseDateOf(Map<String, dynamic> movie) {
    final raw =
        (movie['releaseDate'] ??
                movie['release_date'] ??
                movie['firstAirDate'] ??
                movie['first_air_date'])
            as String?;
    if (raw == null || raw.isEmpty) return null;
    return _dateCache.putIfAbsent(raw, () => DateTime.tryParse(raw));
  }

  /// `watchedAt` has been saved as text, as a number and as a Firestore
  /// timestamp over time.
  static DateTime? watchedDateOf(Map<String, dynamic> movie) {
    final Object? raw = movie['watchedAt'];
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw.trim());
    if (raw is num) {
      final value = raw.toInt();
      return DateTime.fromMillisecondsSinceEpoch(
        value < 10000000000 ? value * 1000 : value,
      );
    }
    try {
      return (raw as dynamic).toDate() as DateTime;
    } catch (_) {
      return null;
    }
  }

  /// Newest first; movies without a date go last, in the order they came.
  static List<Map<String, dynamic>> _newestFirst(
    List<Map<String, dynamic>> movies,
    DateTime? Function(Map<String, dynamic>) dateOf,
  ) {
    final keyed = [
      for (final (i, movie) in movies.indexed)
        (movie: movie, date: dateOf(movie), order: i),
    ];
    keyed.sort((a, b) {
      final aDate = a.date, bDate = b.date;
      if (aDate != null && bDate != null) {
        final byDate = bDate.compareTo(aDate);
        if (byDate != 0) return byDate;
      } else if (aDate != null) {
        return -1;
      } else if (bDate != null) {
        return 1;
      }
      return a.order.compareTo(b.order);
    });
    return [for (final entry in keyed) entry.movie];
  }
}
