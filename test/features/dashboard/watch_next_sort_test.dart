import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/dashboard/presentation/models/enriched_show.dart';
import 'package:popverse/features/dashboard/presentation/pages/dashboard_page.dart';

EnrichedShow _show({
  required int id,
  bool isPremiere = false,
  bool isNew = false,
  DateTime? upcomingAirDate,
  String? firstAirDate,
  String? lastWatchedAt,
}) {
  return EnrichedShow(
    rawShowData: {
      'id': id,
      'firstAirDate': ?firstAirDate,
      'lastWatchedAt': ?lastWatchedAt,
    },
    episodeCode: 'S01 | E01',
    episodeTitle: 'Episode',
    isPremiere: isPremiere,
    isNew: isNew,
    isUpToDate: false,
    targetSeason: 1,
    targetEpisode: 1,
    watchlistStatus: 'WATCH_NEXT',
    upcomingEpisodeCode: 'TBA',
    upcomingEpisodeTitle: '',
    upcomingIsPremiere: false,
    upcomingIsNew: false,
    upcomingAirDate: upcomingAirDate,
    hasUpcoming: upcomingAirDate != null,
  );
}

void main() {
  group('DashboardPage.compareWatchNext', () {
    test('prioritizes PREMIERE over NEW over untagged shows', () {
      final untagged = _show(id: 1, firstAirDate: '2026-12-01');
      final newShow = _show(id: 2, isNew: true, firstAirDate: '2020-01-01');
      final premiere = _show(id: 3, isPremiere: true, firstAirDate: '2010-01-01');

      final list = [untagged, newShow, premiere]
        ..sort(DashboardPage.compareWatchNext);

      expect(list.map((s) => s.rawShowData['id']), [3, 2, 1]);
    });

    test('orders untagged shows by most recently watched activity first', () {
      final older = _show(id: 1, firstAirDate: '2026-12-01');
      final recent = _show(id: 2, firstAirDate: '2012-05-01');
      final unwatched = _show(id: 3, firstAirDate: '2026-12-20');

      final lastWatched = {
        1: DateTime(2026, 12, 20),
        2: DateTime(2026, 12, 28),
      };

      final list = [older, unwatched, recent]
        ..sort(
          (a, b) => DashboardPage.compareWatchNext(
            a,
            b,
            lastWatchedByShowId: lastWatched,
          ),
        );

      expect(list.map((s) => s.rawShowData['id']), [2, 1, 3]);
    });

    test('orders by soonest upcomingAirDate before firstAirDate fallback', () {
      final laterAir = _show(
        id: 1,
        upcomingAirDate: DateTime(2027, 1, 15),
        firstAirDate: '2026-12-01',
      );
      final soonerAir = _show(
        id: 2,
        upcomingAirDate: DateTime(2027, 1, 2),
        firstAirDate: '2018-01-01',
      );
      final noAir = _show(id: 3, firstAirDate: '2026-12-25');

      final list = [noAir, laterAir, soonerAir]
        ..sort(DashboardPage.compareWatchNext);

      expect(list.map((s) => s.rawShowData['id']), [2, 1, 3]);
    });

    test('falls back to firstAirDate descending when other signals tie', () {
      final oldShow = _show(id: 1, firstAirDate: '2015-03-01');
      final newShow = _show(id: 2, firstAirDate: '2025-07-01');

      final list = [oldShow, newShow]..sort(DashboardPage.compareWatchNext);

      expect(list.map((s) => s.rawShowData['id']), [2, 1]);
    });
  });
}
