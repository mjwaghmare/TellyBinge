import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/widgets/section_header.dart';
import '../features/dashboard/presentation/models/enriched_show.dart';
import '../features/dashboard/presentation/widgets/episode_progress_card.dart';
import '../features/dashboard/presentation/widgets/upcoming_episode_card.dart';
import '../features/movies/presentation/widgets/movie_ticket_card.dart';
import '../features/profile/presentation/widgets/profile_stats_widgets.dart';

/// What a guest sees, blurred, behind the sign-in prompt on the Shows,
/// Movies and Profile tabs: the tab's real widgets filled with sample data
/// and bundled posters, so it works offline and never touches Firestore.
///
/// [AuthRequiredView] blurs these, ignores taps on them and hides them from
/// screen readers. Nothing here needs an account or a cubit.

Widget _label(String title) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Center(child: GroupLabel(title)),
    );

EnrichedShow _sampleShow({
  required int id,
  required String name,
  required String poster,
  required String code,
  required String title,
  String? extraCount,
  bool isNew = false,
  String upcomingCode = '',
  String upcomingTitle = '',
  int? daysLeft,
  String? network,
}) {
  return EnrichedShow(
    rawShowData: {'id': id, 'name': name, 'posterAsset': poster},
    episodeCode: code,
    episodeTitle: title,
    extraCount: extraCount,
    isPremiere: false,
    isNew: isNew,
    isUpToDate: false,
    targetSeason: 1,
    targetEpisode: 1,
    watchlistStatus: 'WATCH_NEXT',
    upcomingEpisodeCode: upcomingCode,
    upcomingEpisodeTitle: upcomingTitle,
    upcomingIsPremiere: false,
    upcomingIsNew: false,
    upcomingAirDate: daysLeft == null
        ? null
        : DateUtils.dateOnly(DateTime.now()).add(Duration(days: daysLeft)),
    upcomingNetworkName: network,
    upcomingDaysLeft: daysLeft,
    hasUpcoming: daysLeft != null,
  );
}

/// The Shows tab: Watch Next and Upcoming episode cards.
class ShowsGuestPreview extends StatelessWidget {
  const ShowsGuestPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final watchNext = [
      _sampleShow(
        id: 1,
        name: 'The Last of Us',
        poster: 'assets/images/posters/the_last_of_us.webp',
        code: 'S01 | E03',
        title: 'Long, Long Time',
        extraCount: '+4',
        isNew: true,
      ),
      _sampleShow(
        id: 2,
        name: 'Severance',
        poster: 'assets/images/posters/severance.webp',
        code: 'S02 | E04',
        title: "Woe's Hollow",
      ),
      _sampleShow(
        id: 3,
        name: 'Band of Brothers',
        poster: 'assets/images/posters/band_of_brothers.webp',
        code: 'S01 | E02',
        title: 'Day of Days',
      ),
    ];
    final upcoming = [
      _sampleShow(
        id: 4,
        name: 'Lost',
        poster: 'assets/images/posters/lost.webp',
        code: '',
        title: '',
        upcomingCode: 'S04 | E05',
        upcomingTitle: 'The Constant',
        daysLeft: 2,
        network: 'ABC',
      ),
      _sampleShow(
        id: 5,
        name: 'Bridgerton',
        poster: 'assets/images/posters/bridgerton.webp',
        code: '',
        title: '',
        upcomingCode: 'S01 | E01',
        upcomingTitle: 'Diamond of the First Water',
        daysLeft: 6,
        network: 'Netflix',
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _label('Watch next'),
        for (final show in watchNext)
          EpisodeProgressCard(
            key: ValueKey('guest_show_${show.rawShowData['id']}'),
            enrichedShow: show,
            isGridView: false,
          ),
        AppSpacing.gapH16,
        _label('Upcoming'),
        for (final show in upcoming)
          UpcomingEpisodeCard(
            key: ValueKey('guest_upcoming_${show.rawShowData['id']}'),
            enrichedShow: show,
          ),
      ],
    );
  }
}

/// The Movies tab: Watch Next movie cards.
class MoviesGuestPreview extends StatelessWidget {
  const MoviesGuestPreview({super.key});

  static const _movies = [
    (
      title: 'The Prestige',
      poster: 'assets/images/posters/the_prestige.webp',
      rating: 8.2,
      runtime: '2h 10m',
      genres: 'Drama, Mystery, Science Fiction',
    ),
    (
      title: 'Ford v Ferrari',
      poster: 'assets/images/posters/ford_v_ferrari.webp',
      rating: 8.0,
      runtime: '2h 33m',
      genres: 'Drama, Action, History',
    ),
    (
      title: 'The Martian',
      poster: 'assets/images/posters/the_martian.webp',
      rating: 7.7,
      runtime: '2h 21m',
      genres: 'Drama, Adventure, Science Fiction',
    ),
    (
      title: 'Inside Out 2',
      poster: 'assets/images/posters/inside_out_2.webp',
      rating: 7.6,
      runtime: '1h 37m',
      genres: 'Animation, Adventure, Comedy',
    ),
    (
      title: 'Wicked',
      poster: 'assets/images/posters/wicked.webp',
      rating: 6.9,
      runtime: '2h 42m',
      genres: 'Drama, Romance, Fantasy',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _label('Watch next'),
        for (final movie in _movies)
          MovieTicketCard(
            title: movie.title,
            poster: movie.poster,
            voteAverage: movie.rating,
            runtimeLabel: movie.runtime,
            genres: movie.genres,
          ),
      ],
    );
  }
}

/// The Profile tab: the three stat columns and an open activity heatmap.
class ProfileGuestPreview extends StatelessWidget {
  const ProfileGuestPreview({super.key});

  /// A believable month of activity: a few busy weekends, quiet weekdays.
  static Map<DateTime, int> sampleCounts(DateTime month) {
    const pattern = [0, 1, 0, 2, 0, 3, 4, 1, 0, 0, 2, 1, 3, 4];
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    return {
      for (int day = 1; day <= days; day++)
        DateTime(month.year, month.month, day): pattern[day % pattern.length],
    };
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // Last month, so no day of the sample is still to come.
    final month = DateTime(now.year, now.month - 1);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: ProfileStatColumn(
                  icon: Icon(Icons.tv_rounded, color: context.primary, size: 18),
                  count: '486',
                  label: 'Episodes watched',
                  timeSpent: estimatedEpisodeTime(486),
                  isSelected: true,
                ),
              ),
              const ProfileStatDivider(),
              Expanded(
                child: ProfileStatColumn(
                  icon: Icon(Icons.movie_rounded, color: context.primary, size: 18),
                  count: '86',
                  label: 'Movies watched',
                  timeSpent: '7d 2h',
                ),
              ),
              const ProfileStatDivider(),
              const Expanded(
                child: ProfileStatColumn(
                  icon: Icon(Icons.emoji_events_rounded, color: AppColors.gold, size: 18),
                  count: '12',
                  label: 'Achievements',
                  timeSpent: '12 of 40',
                  accentColor: AppColors.gold,
                ),
              ),
            ],
          ),
        ),
        AppSpacing.gapH16,
        HeatmapMonthPage(
          month: month,
          counts: sampleCounts(month),
          isMovies: false,
        ),
        AppSpacing.gapH4,
        const HeatmapLegend(),
      ],
    );
  }
}
