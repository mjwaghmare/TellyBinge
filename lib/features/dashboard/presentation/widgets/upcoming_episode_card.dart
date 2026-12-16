import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formats.dart';
import '../../../show_details/presentation/pages/show_details_page.dart';
import '../models/enriched_show.dart';
import 'episode_card_layout.dart';
import '../../../../core/theme/app_radius.dart';

class UpcomingEpisodeCard extends StatelessWidget {
  final EnrichedShow enrichedShow;

  const UpcomingEpisodeCard({super.key, required this.enrichedShow});

  /// Same right-hand element on every card: days until it airs.
  Widget _buildCountdown(BuildContext context) {
    final daysLeft = enrichedShow.upcomingDaysLeft;
    if (daysLeft == null || daysLeft < 0) return const SizedBox.shrink();
    final unit = daysLeft == 1 ? 'DAY' : 'DAYS';
    return Semantics(
      label: daysLeft == 1 ? 'Airs in 1 day' : 'Airs in $daysLeft days',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$daysLeft',
            style: AppTextStyles.xl.copyWith(
              color: context.textPrimary,
              height: 1.0,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            unit,
            style: AppTextStyles.xxs.copyWith(
              color: context.textSecondary,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  /// "Fri 26 Dec · Apple TV". TMDB gives air dates without a time, so no
  /// time is shown rather than a guessed one.
  String? _scheduleLine() {
    final date = enrichedShow.upcomingAirDate;
    final network = enrichedShow.upcomingNetworkName;
    final parts = [
      if (date != null) DateFormats.weekdayDayMonth(date),
      if (network != null && network.isNotEmpty) network,
    ];
    return parts.isEmpty ? null : parts.join('  ·  ');
  }

  @override
  Widget build(BuildContext context) {
    final show = enrichedShow;
    final isDummy = show.rawShowData['id'] == -1;
    final String showTitle = show.rawShowData['name'] ?? 'Unknown';

    final String rawBackdrop = show.rawShowData['backdropPath']?.toString() ?? '';
    final String rawPoster = show.rawShowData['posterPath']?.toString() ?? '';
    // A bundled poster (guest preview) wins over the TMDB paths.
    final String? posterAsset = show.rawShowData['posterAsset'] as String?;
    final imageUrl = posterAsset ??
        (rawBackdrop.isNotEmpty
        ? AppConstants.tmdbImageUrl(rawBackdrop, size: 'w500')
        : (rawPoster.isNotEmpty
            ? AppConstants.tmdbImageUrl(rawPoster, size: 'w500')
            : ''));

    return GestureDetector(
      onTap: () {
        if (isDummy) return;
        final showId = show.rawShowData['id'];
        Navigator.push(
          context,
          CupertinoPageRoute(
            builder: (context) => ShowDetailsPage(
              mediaId: showId,
              mediaType: 'tv',
              title: show.rawShowData['name'] ?? '',
            ),
          ),
        );
      },
      child: Container(
        margin: AppSpacing.cardMargin,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: EpisodeCardLayout(
          imageUrl: imageUrl,
          imageWidth: 130,
          showTitle: showTitle,
          episodeCode: show.upcomingEpisodeCode,
          episodeTitle: show.upcomingEpisodeTitle,
          // Only premieres get a badge. The old "LATEST" pill just meant
          // "airs soon", which the countdown already says.
          badgeLabel: show.upcomingIsPremiere ? 'Premiere' : null,
          isDummy: isDummy,
          scheduleLine: isDummy ? null : _scheduleLine(),
          trailing: _buildCountdown(context),
        ),
      ),
    );
  }
}
