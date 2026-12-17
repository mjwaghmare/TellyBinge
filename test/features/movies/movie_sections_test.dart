import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/movies/presentation/models/movie_sections.dart';

void main() {
  final now = DateTime(2026, 12, 17, 12);

  Map<String, dynamic> movie(
    int id, {
    String? release,
    bool watched = false,
    Object? watchedAt,
  }) => {
    'id': id,
    'releaseDate': release,
    'isWatched': watched,
    'watchedAt': watchedAt,
  };

  List<int> ids(List<Map<String, dynamic>> movies) => [
    for (final m in movies) m['id'] as int,
  ];

  test('splits by watched first, then by release date', () {
    final sections = MovieSections.from([
      movie(1, release: '2026-01-01'),
      movie(2, release: '2026-12-17'),
      movie(3, release: '2026-12-18'),
      movie(4),
      movie(5, release: ''),
      movie(6, release: '2020-01-01', watched: true, watchedAt: '2026-12-01'),
    ], now: now);
    expect(ids(sections.watchNext), [2, 1]);
    expect(ids(sections.upcoming), [3, 4, 5]);
    expect(ids(sections.history), [6]);
  });

  test('a watched movie without a release date is history, not upcoming', () {
    final sections = MovieSections.from([movie(1, watched: true)], now: now);
    expect(sections.upcoming, isEmpty);
    expect(ids(sections.history), [1]);
  });

  test('history is newest first whatever form watchedAt was saved in', () {
    final sections = MovieSections.from([
      movie(1, watched: true),
      movie(2, watched: true, watchedAt: '2026-12-01T10:00:00'),
      movie(3, watched: true, watchedAt: DateTime(2026, 12, 3)),
      movie(
        4,
        watched: true,
        watchedAt: DateTime(2026, 12, 2).millisecondsSinceEpoch,
      ),
      movie(
        5,
        watched: true,
        watchedAt: DateTime(2026, 12, 4).millisecondsSinceEpoch ~/ 1000,
      ),
      movie(6, watched: true, watchedAt: 'null'),
    ], now: now);
    expect(ids(sections.history), [5, 3, 4, 2, 1, 6]);
  });
}
