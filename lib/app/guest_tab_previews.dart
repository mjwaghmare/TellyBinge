import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/widgets/section_header.dart';
import '../features/dashboard/presentation/models/enriched_show.dart';
import '../features/dashboard/presentation/widgets/episode_progress_card.dart';
import '../features/dashboard/presentation/widgets/upcoming_episode_card.dart';
import '../features/movies/presentation/widgets/movie_progress_card_body.dart';
import '../features/profile/presentation/widgets/profile_stats_widgets.dart';
import '../core/theme/app_radius.dart';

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
        name: 'Stranger Things',
        poster: 'assets/images/posters/stranger_things.webp',
        code: 'S04 | E05',
        title: 'Chapter Five: The Nina Project',
        extraCount: '+4',
        isNew: true,
      ),
      _sampleShow(
        id: 2,
        name: 'Reacher',
        poster: 'assets/images/posters/reacher.webp',
        code: 'S02 | E03',
        title: 'Picture Says It All',
      ),
      _sampleShow(
        id: 3,
        name: 'Chernobyl',
        poster: 'assets/images/posters/chernobyl.webp',
        code: 'S01 | E02',
        title: 'Please Remain Calm',
      ),
    ];
    final upcoming = [
      _sampleShow(
        id: 4,
        name: 'From',
        poster: 'assets/images/posters/from.webp',
        code: '',
        title: '',
        upcomingCode: 'S03 | E08',
        upcomingTitle: 'Revelations',
        daysLeft: 2,
        network: 'MGM+',
      ),
      _sampleShow(
        id: 5,
        name: 'Sex Education',
        poster: 'assets/images/posters/sex_education.webp',
        code: '',
        title: '',
        upcomingCode: 'S04 | E01',
        upcomingTitle: 'Episode 1',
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
      title: 'Dune',
      poster: 'assets/images/posters/dune.webp',
      rating: 7.8,
      runtime: '2h 35m',
      genres: 'Science Fiction, Adventure',
    ),
    (
      title: 'Oppenheimer',
      poster: 'assets/images/posters/oppenheimer.webp',
      rating: 8.1,
      runtime: '3h 0m',
      genres: 'Drama, History',
    ),
    (
      title: 'Interstellar',
      poster: 'assets/images/posters/interstellar.webp',
      rating: 8.4,
      runtime: '2h 49m',
      genres: 'Adventure, Drama, Science Fiction',
    ),
    (
      title: 'The Dark Knight',
      poster: 'assets/images/posters/the_dark_knight.webp',
      rating: 8.5,
      runtime: '2h 32m',
      genres: 'Action, Crime, Drama',
    ),
    (
      title: 'Top Gun: Maverick',
      poster: 'assets/images/posters/top_gun_maverick.webp',
      rating: 8.2,
      runtime: '2h 11m',
      genres: 'Action, Drama',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _label('Watch next'),
        for (final movie in _movies)
          Container(
            margin: AppSpacing.cardMargin,
            clipBehavior: Clip.antiAlias,
            constraints: const BoxConstraints(minHeight: MovieProgressCardBody.height),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: MovieProgressCardBody(
              title: movie.title,
              posterAsset: movie.poster,
              voteAverage: movie.rating,
              runtimeLabel: movie.runtime,
              genres: movie.genres,
            ),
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
