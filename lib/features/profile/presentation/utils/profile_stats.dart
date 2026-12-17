import '../../../../core/services/widget_service.dart';
import '../../../auth/domain/models/user_model.dart';
import '../../../dashboard/presentation/cubit/tv_show_watchlist_state.dart';
import '../../../movies/presentation/cubit/movie_watchlist_state.dart';
import '../widgets/profile_stats_widgets.dart';

typedef ProfileStats = ({
  int watchedMoviesCount,
  int totalMovieMinutes,
  int watchedShowsCount,
  int totalEpisodesCount,
  int totalShowMinutes,
});

ProfileStats computeProfileStats(
  MovieWatchlistState movieState,
  TvShowWatchlistState showState,
) {
  final watchedMovies = movieState is MovieWatchlistSuccess
      ? movieState.movies
            .where((m) => m['isWatched'] as bool? ?? false)
            .toList()
      : const <Map<String, dynamic>>[];
  final shows = showState is TvShowWatchlistSuccess
      ? showState.shows
      : const <Map<String, dynamic>>[];
  final episodes = shows.fold<int>(
    0,
    (sum, s) => sum + ((s['watchedEpisodes'] as Iterable?)?.length ?? 0),
  );

  return (
    watchedMoviesCount: watchedMovies.length,
    totalMovieMinutes: watchedMovies.fold<int>(
      0,
      (sum, m) => sum + ((m['runtime'] as num?)?.toInt() ?? 0),
    ),
    watchedShowsCount: shows.length,
    totalEpisodesCount: episodes,
    totalShowMinutes: estimatedEpisodeMinutes(episodes),
  );
}

/// Exact watch time, such as "151d 6h 32m".
String formatWatchTime(int minutes) {
  if (minutes == 0) return '0m';
  final d = minutes ~/ (24 * 60);
  final h = (minutes % (24 * 60)) ~/ 60;
  final m = minutes % 60;
  return [
    if (d > 0) '${d}d',
    if (h > 0) '${h}h',
    if (m > 0) '${m}m',
  ].join(' ');
}

typedef StatsWidgetWriter =
    Future<void> Function({
      required String userName,
      required int showsCount,
      required int episodesCount,
      required String showsFormattedTime,
      required int moviesCount,
      required String moviesFormattedTime,
    });

/// Keeps the home screen stats widget in step with the watchlists. Lives in
/// the shell, not the Profile page, which isn't built until it is opened.
class StatsWidgetPublisher {
  StatsWidgetPublisher({this.write = WidgetService.updateProfileStatsWidget});

  final StatsWidgetWriter write;
  (String, ProfileStats)? _last;

  /// Writes only when both lists are loaded and something has changed.
  void publish(
    UserModel user,
    MovieWatchlistState movieState,
    TvShowWatchlistState showState,
  ) {
    if (movieState is! MovieWatchlistSuccess ||
        showState is! TvShowWatchlistSuccess) {
      return;
    }
    final name = user.displayName.isNotEmpty
        ? user.displayName
        : user.email.split('@').first;
    final stats = computeProfileStats(movieState, showState);
    final next = (name.isEmpty ? 'User' : name, stats);
    if (next == _last) return;
    _last = next;
    write(
      userName: next.$1,
      showsCount: stats.watchedShowsCount,
      episodesCount: stats.totalEpisodesCount,
      showsFormattedTime: estimatedEpisodeTime(stats.totalEpisodesCount),
      moviesCount: stats.watchedMoviesCount,
      moviesFormattedTime: formatWatchTime(stats.totalMovieMinutes),
    );
  }

  /// Call on sign-out, so the next account always writes its own numbers.
  void reset() => _last = null;
}
