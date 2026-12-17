import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/auth/domain/models/user_model.dart';
import 'package:popverse/features/dashboard/presentation/cubit/tv_show_watchlist_state.dart';
import 'package:popverse/features/movies/presentation/cubit/movie_watchlist_state.dart';
import 'package:popverse/features/profile/presentation/utils/profile_stats.dart';

void main() {
  const user = UserModel(
    uid: 'u',
    email: 'sam@example.com',
    displayName: '',
    photoUrl: '',
  );
  const movies = MovieWatchlistSuccess([
    {'id': 1, 'isWatched': true, 'runtime': 90},
    {'id': 2, 'isWatched': true, 'runtime': 60},
    {'id': 3, 'isWatched': false, 'runtime': 500},
  ]);
  const shows = TvShowWatchlistSuccess([
    {
      'id': 1,
      'watchedEpisodes': ['1-1', '1-2'],
    },
    {'id': 2},
  ]);

  late List<String> writes;
  late StatsWidgetPublisher publisher;

  setUp(() {
    writes = [];
    publisher = StatsWidgetPublisher(
      write:
          ({
            required userName,
            required showsCount,
            required episodesCount,
            required showsFormattedTime,
            required moviesCount,
            required moviesFormattedTime,
          }) async => writes.add(
            '$userName $showsCount $episodesCount $moviesCount '
            '$moviesFormattedTime',
          ),
    );
  });

  test('counts only watched movies and formats the time', () {
    publisher.publish(user, movies, shows);
    expect(writes, ['sam 2 2 2 2h 30m']);
  });

  test('never overwrites the widget with zeros while a list is loading', () {
    publisher.publish(user, movies, TvShowWatchlistInitial());
    publisher.publish(user, MovieWatchlistInitial(), shows);
    expect(writes, isEmpty);
  });

  test('writes once per change, and again after signing out', () {
    publisher.publish(user, movies, shows);
    publisher.publish(user, movies, shows);
    expect(writes, hasLength(1));

    publisher.publish(user, const MovieWatchlistSuccess([]), shows);
    expect(writes.last, 'sam 2 2 0 0m');

    publisher.reset();
    publisher.publish(user, const MovieWatchlistSuccess([]), shows);
    expect(writes, hasLength(3));
  });

  test('formatWatchTime skips empty units', () {
    expect(formatWatchTime(0), '0m');
    expect(formatWatchTime(60), '1h');
    expect(formatWatchTime(24 * 60 + 5), '1d 5m');
  });
}
